// Draws WAIAWAY's minimap button texture: the round day/night badge from make-icon.js on its own (no navy square,
// no halo), cropped so the circle fills the image, with a bigger pin so it still reads at ~20px. Renders it with
// Edge headless on a transparent background at 512px, shrinks that to 64x64 (box filter, premultiplied alpha) and
// writes WAIAWAY/icon.tga (32-bit BGRA, top-left origin, uncompressed) for texture:SetTexture.
//   node art/make-minimap-icon.js                 -> art/icon-minimap.svg, ../WAIAWAY/icon.tga
//   node art/make-minimap-icon.js --preview dir   -> also dir/minimap-preview.png (64px, decoded back from the TGA)
//                                                    and dir/minimap-preview-20.png (20px)
const fs = require('fs'), path = require('path'), os = require('os'), zlib = require('zlib');
const { execFileSync } = require('child_process');
// ARCHIVED 2026-12-19: the first minimap icon, replaced by concept E (art/make-minimap-icon.js). Run from here it
// writes art/old/icon-minimap.svg and art/old/icon.tga (the old texture), never the addon's.
const ART = __dirname, OUT_TGA = path.join(ART, 'icon.tga');
const EDGE = 'C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe';
const f = n => n.toFixed(2);

const C = { x: 200, y: 200, r: 168 };
const HEAD = { x: 200, y: 170, r: 70 }, TIP = { x: 200, y: 336 };
const PIN_SCALE = 1.3, PIN_CENTER = { x: 200, y: 222 }; // the pin is drawn bigger around this point

function pinPath() {
  const d = TIP.y - HEAD.y, phi = Math.acos(HEAD.r / d);
  const lx = HEAD.x - HEAD.r * Math.sin(phi), rx = HEAD.x + HEAD.r * Math.sin(phi), ty = HEAD.y + HEAD.r * Math.cos(phi);
  const bow = 10, mid = t => [TIP.x + (t[0] - TIP.x) * 0.5, TIP.y + (t[1] - TIP.y) * 0.5];
  const [mlx, mly] = mid([lx, ty]), [mrx, mry] = mid([rx, ty]);
  return `M${TIP.x},${TIP.y} Q${f(mlx - bow)},${f(mly - 2)} ${f(lx)},${f(ty)} ` +
    `A${HEAD.r},${HEAD.r} 0 1 1 ${f(rx)},${f(ty)} Q${f(mrx + bow)},${f(mry - 2)} ${TIP.x},${TIP.y} Z`;
}
const sparkle = (x, y, r, fill = '#FFF7D6') =>
  `<path d="M${x},${y - r} Q${x + r * 0.18},${y - r * 0.18} ${x + r},${y} Q${x + r * 0.18},${y + r * 0.18} ${x},${y + r} ` +
  `Q${x - r * 0.18},${y + r * 0.18} ${x - r},${y} Q${x - r * 0.18},${y - r * 0.18} ${x},${y - r} Z" fill="${fill}"/>`;
function pine(x, base, h, fill) {
  const w = h * 0.52, tiers = [[0, 1], [0.28, 0.8], [0.52, 0.58]];
  return tiers.map(([up, s]) => {
    const b = base - h * 0.12 - up * h * 0.95, top = b - h * 0.48 * s - (up === 0.52 ? h * 0.06 : 0);
    return `<polygon points="${f(x - w * s / 2)},${f(b)} ${f(x)},${f(top)} ${f(x + w * s / 2)},${f(b)}" fill="${fill}"/>`;
  }).join('') + `<rect x="${f(x - h * 0.045)}" y="${f(base - h * 0.14)}" width="${f(h * 0.09)}" height="${f(h * 0.16)}" fill="${fill}"/>`;
}

// the view is the badge plus its dark rim (outer edge at r + 5), nothing else
const V = C.r + 5;
const svg = `<svg xmlns="http://www.w3.org/2000/svg" width="400" height="400" viewBox="${C.x - V} ${C.y - V} ${2 * V} ${2 * V}">
  <defs>
    <linearGradient id="day" x1="0" y1="0" x2="1" y2="1">
      <stop offset="0" stop-color="#3FA2E8"/><stop offset="0.32" stop-color="#8FD0F2"/><stop offset="0.5" stop-color="#FFD58C"/>
    </linearGradient>
    <linearGradient id="night" x1="1" y1="1" x2="0" y2="0">
      <stop offset="0" stop-color="#0A0F33"/><stop offset="0.35" stop-color="#1B1F5E"/><stop offset="0.5" stop-color="#3A2A7A"/>
    </linearGradient>
    <radialGradient id="sun" cx="0.4" cy="0.38" r="0.65">
      <stop offset="0" stop-color="#FFFBE0"/><stop offset="0.55" stop-color="#FFD94A"/><stop offset="1" stop-color="#FF9F1C"/>
    </radialGradient>
    <linearGradient id="gold" x1="0" y1="0" x2="0.35" y2="1">
      <stop offset="0" stop-color="#FFF0A8"/><stop offset="0.35" stop-color="#FFC93C"/><stop offset="0.75" stop-color="#E39614"/><stop offset="1" stop-color="#A8630A"/>
    </linearGradient>
    <radialGradient id="iris" cx="0.42" cy="0.38" r="0.7">
      <stop offset="0" stop-color="#8FF3FF"/><stop offset="0.5" stop-color="#1FB3D1"/><stop offset="1" stop-color="#0A5E85"/>
    </radialGradient>
    <radialGradient id="socket" cx="0.5" cy="0.4" r="0.6">
      <stop offset="0" stop-color="#2A2F66"/><stop offset="1" stop-color="#11132E"/>
    </radialGradient>
    <linearGradient id="ridge" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0" stop-color="#3B3F78"/><stop offset="1" stop-color="#22264F"/>
    </linearGradient>
    <clipPath id="badge"><circle cx="${C.x}" cy="${C.y}" r="${C.r}"/></clipPath>
    <filter id="glow" x="-50%" y="-50%" width="200%" height="200%"><feGaussianBlur stdDeviation="10"/></filter>
  </defs>

  <g clip-path="url(#badge)">
    <polygon points="0,0 400,0 0,400" fill="url(#day)"/>
    <polygon points="400,0 400,400 0,400" fill="url(#night)"/>
    <line x1="400" y1="0" x2="0" y2="400" stroke="#FFF3C4" stroke-width="3" opacity="0.6"/>

    <g transform="translate(96 112) scale(1.15)">
      <circle r="40" fill="#FFE27A" opacity="0.55" filter="url(#glow)"/>
      ${Array.from({ length: 12 }, (_, i) => `<rect x="-4" y="-46" width="8" height="12" rx="4" fill="#FFD23F" transform="rotate(${i * 30})"/>`).join('')}
      <circle r="28" fill="url(#sun)" stroke="#C9740E" stroke-width="3"/>
    </g>

    <g transform="translate(322 190) scale(1.15)">
      <circle r="34" fill="#C9C4FF" opacity="0.35" filter="url(#glow)"/>
      <path d="M8,-26 A27,27 0 1 0 22,16 A21,21 0 1 1 8,-26 Z" fill="#F4F1FF" stroke="#8C86D8" stroke-width="2.5" stroke-linejoin="round"/>
    </g>
    ${sparkle(300, 126, 11)}
    ${sparkle(352, 262, 9)}

    <path d="M0,320 L52,262 L82,284 L122,232 L170,292 L230,300 L272,254 L304,276 L330,244 L400,310 L400,400 L0,400 Z" fill="url(#ridge)"/>
    <path d="M108,250 L122,232 L136,250 L129,246 L122,252 L115,246 Z" fill="#EAF2FF"/>
    <path d="M320,256 L330,244 L341,256 L335,253 L330,258 L325,253 Z" fill="#EAF2FF"/>
    <path d="M0,330 Q60,290 130,312 Q170,324 200,330 Q260,318 300,304 Q350,292 400,318 L400,400 L0,400 Z" fill="#14173A"/>
    ${pine(300, 310, 58, '#0B0D24')}
    <path d="M0,350 Q80,318 150,340 Q200,354 240,348 Q320,336 400,356 L400,400 L0,400 Z" fill="#0B0D24"/>

    <!-- the pin, bigger than on the avatar -->
    <g transform="translate(${PIN_CENTER.x} ${PIN_CENTER.y}) scale(${PIN_SCALE}) translate(${-PIN_CENTER.x} ${-PIN_CENTER.y})">
      <ellipse cx="${TIP.x}" cy="${TIP.y + 2}" rx="34" ry="8" fill="#000" opacity="0.45"/>
      <path d="${pinPath()}" fill="#FFC93C" opacity="0.5" filter="url(#glow)"/>
      <path d="${pinPath()}" fill="url(#gold)" stroke="#1A1206" stroke-width="9" stroke-linejoin="round"/>
      <path d="M${HEAD.x - 52},${HEAD.y - 26} A${HEAD.r - 10},${HEAD.r - 10} 0 0 1 ${HEAD.x - 14},${HEAD.y - 58}" fill="none" stroke="#FFFBE6" stroke-width="7" stroke-linecap="round" opacity="0.75"/>
      <circle cx="${HEAD.x}" cy="${HEAD.y}" r="48" fill="url(#socket)" stroke="#1A1206" stroke-width="6"/>
      <path d="M${HEAD.x - 40},${HEAD.y} Q${HEAD.x},${HEAD.y - 42} ${HEAD.x + 40},${HEAD.y} Q${HEAD.x},${HEAD.y + 42} ${HEAD.x - 40},${HEAD.y} Z" fill="#FFF8E6" stroke="#0E0A1F" stroke-width="5" stroke-linejoin="round"/>
      <circle cx="${HEAD.x}" cy="${HEAD.y}" r="18" fill="url(#iris)" stroke="#0E0A1F" stroke-width="3"/>
      <circle cx="${HEAD.x}" cy="${HEAD.y}" r="8.5" fill="#06040E"/>
      <circle cx="${HEAD.x - 6}" cy="${HEAD.y - 7}" r="4.5" fill="#FFFFFF"/>
    </g>
  </g>

  <!-- the rim: dark outer ring, thin gold inner line -->
  <circle cx="${C.x}" cy="${C.y}" r="${C.r - 1}" fill="none" stroke="#070915" stroke-width="12"/>
  <circle cx="${C.x}" cy="${C.y}" r="${C.r - 9}" fill="none" stroke="#FFD66B" stroke-width="3.5" opacity="0.8"/>
</svg>`;
fs.writeFileSync(path.join(ART, 'icon-minimap.svg'), svg);

// ---- render with Edge on a transparent page ----
function render(size, out) {
  const html = path.join(os.tmpdir(), `waiaway-minimap-${size}.html`);
  fs.writeFileSync(html, `<!doctype html><html><body style="margin:0;overflow:hidden;background:transparent">` +
    svg.replace('width="400" height="400"', `width="${size}" height="${size}" style="display:block"`) + `</body></html>`);
  if (fs.existsSync(out)) fs.unlinkSync(out);
  execFileSync(EDGE, ['--headless=new', '--disable-gpu', '--hide-scrollbars', '--force-device-scale-factor=1',
    '--default-background-color=00000000',
    '--user-data-dir=' + path.join(os.tmpdir(), 'waiaway-icon-edge'), `--window-size=${size},${size}`, `--screenshot=${out}`,
    'file:///' + html.replace(/\\/g, '/')], { stdio: 'ignore' });
  for (let i = 0; i < 100 && !fs.existsSync(out); i++) Atomics.wait(new Int32Array(new SharedArrayBuffer(4)), 0, 0, 200);
  Atomics.wait(new Int32Array(new SharedArrayBuffer(4)), 0, 0, 500);
  fs.unlinkSync(html);
}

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
render(BIG, tmpPng);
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
  fs.writeFileSync(path.join(dir, 'minimap-preview.png'), encodePNG(64, 64, back.rgba));
  fs.writeFileSync(path.join(dir, 'minimap-preview-20.png'), encodePNG(20, 20, shrink(back.rgba, 64, 64, 20, 20)));
  // and a zoomed copy of the 20px one (nearest neighbour x8) on a minimap-ish grey, to judge it by eye
  const s20 = shrink(back.rgba, 64, 64, 20, 20), Z = 8, zoom = Buffer.alloc(160 * 160 * 4);
  for (let y = 0; y < 160; y++) for (let x = 0; x < 160; x++) {
    const i = ((y / Z | 0) * 20 + (x / Z | 0)) * 4, o = (y * 160 + x) * 4, a = s20[i + 3] / 255;
    for (let c = 0; c < 3; c++) zoom[o + c] = Math.round(s20[i + c] * a + 70 * (1 - a));
    zoom[o + 3] = 255;
  }
  fs.writeFileSync(path.join(dir, 'minimap-preview-20-zoom.png'), encodePNG(160, 160, zoom));
  // the 64px one on the same grey, zoomed x3, to see the edge
  const z64 = Buffer.alloc(192 * 192 * 4);
  for (let y = 0; y < 192; y++) for (let x = 0; x < 192; x++) {
    const i = ((y / 3 | 0) * 64 + (x / 3 | 0)) * 4, o = (y * 192 + x) * 4, a = back.rgba[i + 3] / 255;
    for (let c = 0; c < 3; c++) z64[o + c] = Math.round(back.rgba[i + c] * a + 70 * (1 - a));
    z64[o + 3] = 255;
  }
  fs.writeFileSync(path.join(dir, 'minimap-preview-64-zoom.png'), encodePNG(192, 192, z64));
  console.log('previews in', dir);
}
