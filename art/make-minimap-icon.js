// Draws WAIAWAY's minimap button texture: concept E (the Compass Medallion of make-icon.js, drawing in
// alt/make-alts2.js) as a round medallion on its own, simplified so it reads at ~19px: no navy square or halo, no
// sun / moon / ruby badges sticking out of the ring, no stars, no ring ticks, only the big cloud; the eye hub is
// drawn bigger and the needles wider. The view is cropped to the ring's outer edge so the medallion fills the image,
// transparent outside (antialiased edge). Rendered with Edge headless on a transparent page at 512px, shrunk to
// 64x64 (area filter, premultiplied alpha) and written as WAIAWAY/icon.tga (32-bit BGRA, top-left origin,
// uncompressed) for texture:SetTexture. (The first minimap icon, a pin badge, is archived in art/old/.)
//   node art/make-minimap-icon.js                 -> art/icon-minimap.svg, ../WAIAWAY/icon.tga
//   node art/make-minimap-icon.js --preview dir   -> also, decoded back from the TGA: dir/minimap-preview.png (64px),
//        dir/minimap-preview-20.png (20px), zoomed copies of both on grey (-64-zoom, -20-zoom), and
//        dir/minimap-mockup.png: the texture at 19px in a mock minimap button (31px), and that zoomed x6
const fs = require('fs'), path = require('path'), os = require('os'), zlib = require('zlib');
const { execFileSync } = require('child_process');
const { conceptE } = require('./alt/make-alts2.js');
const ART = __dirname, OUT_TGA = path.join(ART, '..', 'WAIAWAY', 'icon.tga');
const EDGE = 'C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe';

// the ring (alt/make-alts2.js) is centred at 256,256 with radius 190, gold 26 wide in a dark outline 36 wide:
// its outer edge is at 208
const VIEW = 208;
const svg = conceptE({ bg: false, stars: false, clouds: 0, ticks: false, badges: false, hub: 1.65, needle: 1.8, eye: 1.2, view: VIEW });
fs.writeFileSync(path.join(ART, 'icon-minimap.svg'), svg);

const sleep = ms => Atomics.wait(new Int32Array(new SharedArrayBuffer(4)), 0, 0, ms);
// ---- render a page with Edge on a transparent background ----
function shootTransparent(html, w, h, out) {
  const file = path.join(os.tmpdir(), `waiaway-minimap-${process.pid}-${w}x${h}.html`);
  fs.writeFileSync(file, html);
  if (fs.existsSync(out)) fs.unlinkSync(out);
  execFileSync(EDGE, ['--headless=new', '--disable-gpu', '--hide-scrollbars', '--force-device-scale-factor=1',
    '--default-background-color=00000000',
    '--user-data-dir=' + path.join(os.tmpdir(), 'waiaway-icon-edge'), `--window-size=${w},${h}`, `--screenshot=${out}`,
    'file:///' + file.replace(/\\/g, '/')], { stdio: 'ignore' });
  // Edge hands the work to another process and returns early: wait for the file
  for (let i = 0; i < 100 && !fs.existsSync(out); i++) sleep(200);
  sleep(500);
  fs.unlinkSync(file);
}
const page = body => `<!doctype html><html><body style="margin:0;overflow:hidden;background:transparent">${body}</body></html>`;

// ---- a minimal PNG decoder: 8-bit RGBA / RGB, non-interlaced ----
function decodePNG(buf) {
  if (buf.readUInt32BE(0) !== 0x89504e47) throw new Error('not a PNG');
  let pos = 8, w, h, depth, ctype, interlace; const idat = [];
  while (pos < buf.length) {
    const len = buf.readUInt32BE(pos), type = buf.toString('ascii', pos + 4, pos + 8), data = buf.subarray(pos + 8, pos + 8 + len);
    if (type === 'IHDR') { w = data.readUInt32BE(0); h = data.readUInt32BE(4); depth = data[8]; ctype = data[9]; interlace = data[12]; }
    else if (type === 'IDAT') idat.push(data);
    else if (type === 'IEND') break;
    pos += 12 + len;
  }
  if (depth !== 8 || (ctype !== 6 && ctype !== 2) || interlace) throw new Error(`unsupported PNG: depth ${depth} type ${ctype} interlace ${interlace}`);
  const bpp = ctype === 6 ? 4 : 3, stride = w * bpp, raw = zlib.inflateSync(Buffer.concat(idat));
  const px = Buffer.alloc(stride * h); let prev = Buffer.alloc(stride);
  for (let y = 0; y < h; y++) {
    const ft = raw[y * (stride + 1)], line = raw.subarray(y * (stride + 1) + 1, (y + 1) * (stride + 1)), cur = px.subarray(y * stride, (y + 1) * stride);
    for (let i = 0; i < stride; i++) {
      const a = i >= bpp ? cur[i - bpp] : 0, b = prev[i], c = i >= bpp ? prev[i - bpp] : 0;
      let v = line[i];
      if (ft === 1) v += a; else if (ft === 2) v += b; else if (ft === 3) v += (a + b) >> 1;
      else if (ft === 4) { const p = a + b - c, pa = Math.abs(p - a), pb = Math.abs(p - b), pc = Math.abs(p - c); v += pa <= pb && pa <= pc ? a : pb <= pc ? b : c; }
      cur[i] = v & 255;
    }
    prev = cur;
  }
  if (bpp === 4) return { w, h, rgba: px };
  const rgba = Buffer.alloc(w * h * 4);
  for (let i = 0; i < w * h; i++) { rgba[i * 4] = px[i * 3]; rgba[i * 4 + 1] = px[i * 3 + 1]; rgba[i * 4 + 2] = px[i * 3 + 2]; rgba[i * 4 + 3] = 255; }
  return { w, h, rgba };
}

// ---- a minimal PNG encoder (RGBA, filter 0) for previews ----
const CRC = Array.from({ length: 256 }, (_, n) => { let c = n; for (let k = 0; k < 8; k++) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1; return c >>> 0; });
const crc32 = b => { let c = 0xffffffff; for (const x of b) c = CRC[(c ^ x) & 255] ^ (c >>> 8); return (c ^ 0xffffffff) >>> 0; };
function chunk(type, data) {
  const len = Buffer.alloc(4), crc = Buffer.alloc(4), td = Buffer.concat([Buffer.from(type, 'ascii'), data]);
  len.writeUInt32BE(data.length); crc.writeUInt32BE(crc32(td)); return Buffer.concat([len, td, crc]);
}
function encodePNG(w, h, rgba) {
  const ihdr = Buffer.alloc(13); ihdr.writeUInt32BE(w, 0); ihdr.writeUInt32BE(h, 4); ihdr[8] = 8; ihdr[9] = 6;
  const raw = Buffer.alloc((w * 4 + 1) * h);
  for (let y = 0; y < h; y++) rgba.copy(raw, y * (w * 4 + 1) + 1, y * w * 4, (y + 1) * w * 4);
  return Buffer.concat([Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]), chunk('IHDR', ihdr), chunk('IDAT', zlib.deflateSync(raw)), chunk('IEND', Buffer.alloc(0))]);
}

// ---- shrink by an area filter in premultiplied alpha (any ratio) ----
function shrink(src, sw, sh, dw, dh) {
  const out = Buffer.alloc(dw * dh * 4), sx = sw / dw, sy = sh / dh;
  for (let y = 0; y < dh; y++) for (let x = 0; x < dw; x++) {
    let r = 0, g = 0, b = 0, a = 0, wt = 0;
    const x0 = x * sx, x1 = x0 + sx, y0 = y * sy, y1 = y0 + sy;
    for (let yy = Math.floor(y0); yy < Math.ceil(y1); yy++) {
      const fy = Math.min(yy + 1, y1) - Math.max(yy, y0);
      for (let xx = Math.floor(x0); xx < Math.ceil(x1); xx++) {
        const fx = Math.min(xx + 1, x1) - Math.max(xx, x0), k = fx * fy, i = (yy * sw + xx) * 4, al = src[i + 3] / 255;
        r += src[i] * al * k; g += src[i + 1] * al * k; b += src[i + 2] * al * k; a += al * k; wt += k;
      }
    }
    const o = (y * dw + x) * 4, A = a / wt;
    if (A > 0) { out[o] = Math.round(r / a); out[o + 1] = Math.round(g / a); out[o + 2] = Math.round(b / a); }
    out[o + 3] = Math.round(A * 255);
  }
  return out;
}
// ---- nearest-neighbour zoom onto a flat grey, to judge small images by eye ----
function zoomOnGrey(src, w, h, Z, grey = 70) {
  const W = w * Z, H = h * Z, out = Buffer.alloc(W * H * 4);
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
    const i = ((y / Z | 0) * w + (x / Z | 0)) * 4, o = (y * W + x) * 4, a = src[i + 3] / 255;
    for (let c = 0; c < 3; c++) out[o + c] = Math.round(src[i + c] * a + grey * (1 - a));
    out[o + 3] = 255;
  }
  return out;
}

// ---- TGA: type 2, 32 bpp, descriptor 0x28 (8 alpha bits, top-left origin), BGRA ----
function encodeTGA(w, h, rgba) {
  const head = Buffer.alloc(18); head[2] = 2; head.writeUInt16LE(w, 12); head.writeUInt16LE(h, 14); head[16] = 32; head[17] = 0x28;
  const px = Buffer.alloc(w * h * 4);
  for (let i = 0; i < w * h; i++) { px[i * 4] = rgba[i * 4 + 2]; px[i * 4 + 1] = rgba[i * 4 + 1]; px[i * 4 + 2] = rgba[i * 4]; px[i * 4 + 3] = rgba[i * 4 + 3]; }
  return Buffer.concat([head, px]);
}
function decodeTGA(buf) {
  const w = buf.readUInt16LE(12), h = buf.readUInt16LE(14), rgba = Buffer.alloc(w * h * 4);
  for (let i = 0; i < w * h; i++) { const s = 18 + i * 4; rgba[i * 4] = buf[s + 2]; rgba[i * 4 + 1] = buf[s + 1]; rgba[i * 4 + 2] = buf[s]; rgba[i * 4 + 3] = buf[s + 3]; }
  return { w, h, rgba };
}

const BIG = 512, tmpPng = path.join(os.tmpdir(), 'waiaway-minimap-512.png');
shootTransparent(page(svg.replace('<svg ', '<svg style="display:block" ')), BIG, BIG, tmpPng);
const big = decodePNG(fs.readFileSync(tmpPng)); fs.unlinkSync(tmpPng);
if (big.w !== BIG || big.h !== BIG) throw new Error(`Edge gave ${big.w}x${big.h}`);
// make sure the corners really are transparent (the screenshot background must not leak in)
if (big.rgba[3] !== 0) throw new Error('corner pixel is not transparent: alpha ' + big.rgba[3]);
const tga = encodeTGA(64, 64, shrink(big.rgba, BIG, BIG, 64, 64));
fs.writeFileSync(OUT_TGA, tga);
console.log(OUT_TGA, tga.length, 'bytes');

const pv = process.argv.indexOf('--preview');
if (pv > 0 && process.argv[pv + 1]) {
  const dir = path.resolve(process.argv[pv + 1]), back = decodeTGA(fs.readFileSync(OUT_TGA));
  fs.mkdirSync(dir, { recursive: true });
  const p64 = path.join(dir, 'minimap-preview.png'), s20 = shrink(back.rgba, 64, 64, 20, 20);
  fs.writeFileSync(p64, encodePNG(64, 64, back.rgba));
  fs.writeFileSync(path.join(dir, 'minimap-preview-20.png'), encodePNG(20, 20, s20));
  fs.writeFileSync(path.join(dir, 'minimap-preview-20-zoom.png'), encodePNG(160, 160, zoomOnGrey(s20, 20, 20, 8)));
  fs.writeFileSync(path.join(dir, 'minimap-preview-64-zoom.png'), encodePNG(192, 192, zoomOnGrey(back.rgba, 64, 64, 3)));
  // a mock minimap button, laid out like the addon's (31x31 button, 20px dark background and the 19px icon at
  // TOPLEFT 7,-5, the tracking border's ring around them), on a map-ish green, by Edge (which scales the 64px
  // texture down like the game does); then the same zoomed x6 next to it
  const M = 31, url = 'file:///' + p64.replace(/\\/g, '/');
  const mock = `<div style="position:relative;width:${M}px;height:${M}px;background:#4E5E3A">
    <svg width="${M}" height="${M}" style="position:absolute;left:0;top:0">
      <circle cx="17" cy="15" r="10" fill="#0B0B0B"/></svg>
    <img src="${url}" style="position:absolute;left:7px;top:5px;width:19px;height:19px">
    <svg width="${M}" height="${M}" style="position:absolute;left:0;top:0">
      <circle cx="16.5" cy="14.5" r="12.2" fill="none" stroke="#1A1408" stroke-width="4.4"/>
      <circle cx="16.5" cy="14.5" r="12.2" fill="none" stroke="#B89A5A" stroke-width="2.2"/>
      <circle cx="16.5" cy="14.5" r="10.4" fill="none" stroke="#2A2418" stroke-width="0.9"/></svg></div>`;
  const tmpMock = path.join(os.tmpdir(), 'waiaway-minimap-mock.png');
  shootTransparent(page(mock), M, M, tmpMock);
  const m = decodePNG(fs.readFileSync(tmpMock)); fs.unlinkSync(tmpMock);
  const Z = 6, zm = zoomOnGrey(m.rgba, M, M, Z), W = M + 8 + M * Z, H = M * Z, sheet = Buffer.alloc(W * H * 4);
  for (let i = 0; i < W * H; i++) { sheet[i * 4] = sheet[i * 4 + 1] = sheet[i * 4 + 2] = 70; sheet[i * 4 + 3] = 255; }
  for (let y = 0; y < M; y++) m.rgba.copy(sheet, (y * W) * 4, y * M * 4, (y + 1) * M * 4);
  for (let y = 0; y < H; y++) zm.copy(sheet, (y * W + M + 8) * 4, y * M * Z * 4, (y + 1) * M * Z * 4);
  fs.writeFileSync(path.join(dir, 'minimap-mockup.png'), encodePNG(W, H, sheet));
  console.log('previews in', dir);
}
