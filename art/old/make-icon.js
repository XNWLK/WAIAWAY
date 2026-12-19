// Draws WAIAWAY's icon (CurseForge avatar): a round badge split diagonally into day (upper left, sun and a small
// cloud) and night (lower right, crescent moon and stars), a landscape silhouette along the bottom (snowy peaks,
// a pine, a dune) for the biomes, and in front a gold map pin with an eye in its head - "where am I" and
// "who are you". Writes art/icon.svg, then art/icon-512.png and art/icon-400.png with Edge headless (same way as
// XNShards' icon).
//   node art/make-icon.js                  -> icon.svg, icon-512.png, icon-400.png
//   node art/make-icon.js --small out.png  -> also a 64px preview at out.png, to check it reads as a tiny avatar
// ARCHIVED 2026-12-19: the first icon (pin badge), replaced by concept E (art/make-icon.js). Run from here it
// writes into art/old/.
const fs = require('fs'), path = require('path'), os = require('os'), { execFileSync } = require('child_process');
const ART = __dirname;
const EDGE = 'C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe';
const f = n => n.toFixed(2);

const C = { x: 200, y: 200, r: 168 }; // the badge

// the map pin: round head, straight sides meeting the circle at its tangent points, tip on the ground
const HEAD = { x: 200, y: 170, r: 70 }, TIP = { x: 200, y: 336 };
function pinPath() {
  const d = TIP.y - HEAD.y, phi = Math.acos(HEAD.r / d);
  const lx = HEAD.x - HEAD.r * Math.sin(phi), rx = HEAD.x + HEAD.r * Math.sin(phi), ty = HEAD.y + HEAD.r * Math.cos(phi);
  // the sides bow out a little so the pin looks full rather than like a cone
  const bow = 10, mid = t => [TIP.x + (t[0] - TIP.x) * 0.5, TIP.y + (t[1] - TIP.y) * 0.5];
  const [mlx, mly] = mid([lx, ty]), [mrx, mry] = mid([rx, ty]);
  return `M${TIP.x},${TIP.y} Q${f(mlx - bow)},${f(mly - 2)} ${f(lx)},${f(ty)} ` +
    `A${HEAD.r},${HEAD.r} 0 1 1 ${f(rx)},${f(ty)} Q${f(mrx + bow)},${f(mry - 2)} ${TIP.x},${TIP.y} Z`;
}

// a four-point sparkle
const sparkle = (x, y, r, fill = '#FFF7D6') =>
  `<path d="M${x},${y - r} Q${x + r * 0.18},${y - r * 0.18} ${x + r},${y} Q${x + r * 0.18},${y + r * 0.18} ${x},${y + r} ` +
  `Q${x - r * 0.18},${y + r * 0.18} ${x - r},${y} Q${x - r * 0.18},${y - r * 0.18} ${x},${y - r} Z" fill="${fill}"/>`;

// a pine: three stacked triangles and a trunk
function pine(x, base, h, fill) {
  const w = h * 0.52, tiers = [[0, 1], [0.28, 0.8], [0.52, 0.58]];
  return tiers.map(([up, s]) => {
    const b = base - h * 0.12 - up * h * 0.95, top = b - h * 0.48 * s - (up === 0.52 ? h * 0.06 : 0);
    return `<polygon points="${f(x - w * s / 2)},${f(b)} ${f(x)},${f(top)} ${f(x + w * s / 2)},${f(b)}" fill="${fill}"/>`;
  }).join('') + `<rect x="${f(x - h * 0.045)}" y="${f(base - h * 0.14)}" width="${f(h * 0.09)}" height="${f(h * 0.16)}" fill="${fill}"/>`;
}

const svg = `<svg xmlns="http://www.w3.org/2000/svg" width="400" height="400" viewBox="0 0 400 400">
  <defs>
    <radialGradient id="field" cx="0.5" cy="0.45" r="0.75">
      <stop offset="0" stop-color="#1E2447"/>
      <stop offset="0.7" stop-color="#0D1128"/>
      <stop offset="1" stop-color="#060814"/>
    </radialGradient>
    <linearGradient id="day" x1="0" y1="0" x2="1" y2="1">
      <stop offset="0" stop-color="#3FA2E8"/>
      <stop offset="0.32" stop-color="#8FD0F2"/>
      <stop offset="0.5" stop-color="#FFD58C"/>
    </linearGradient>
    <linearGradient id="night" x1="1" y1="1" x2="0" y2="0">
      <stop offset="0" stop-color="#0A0F33"/>
      <stop offset="0.35" stop-color="#1B1F5E"/>
      <stop offset="0.5" stop-color="#3A2A7A"/>
    </linearGradient>
    <radialGradient id="sun" cx="0.4" cy="0.38" r="0.65">
      <stop offset="0" stop-color="#FFFBE0"/>
      <stop offset="0.55" stop-color="#FFD94A"/>
      <stop offset="1" stop-color="#FF9F1C"/>
    </radialGradient>
    <linearGradient id="gold" x1="0" y1="0" x2="0.35" y2="1">
      <stop offset="0" stop-color="#FFF0A8"/>
      <stop offset="0.35" stop-color="#FFC93C"/>
      <stop offset="0.75" stop-color="#E39614"/>
      <stop offset="1" stop-color="#A8630A"/>
    </linearGradient>
    <radialGradient id="iris" cx="0.42" cy="0.38" r="0.7">
      <stop offset="0" stop-color="#8FF3FF"/>
      <stop offset="0.5" stop-color="#1FB3D1"/>
      <stop offset="1" stop-color="#0A5E85"/>
    </radialGradient>
    <radialGradient id="socket" cx="0.5" cy="0.4" r="0.6">
      <stop offset="0" stop-color="#2A2F66"/>
      <stop offset="1" stop-color="#11132E"/>
    </radialGradient>
    <linearGradient id="ridge" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0" stop-color="#3B3F78"/>
      <stop offset="1" stop-color="#22264F"/>
    </linearGradient>
    <clipPath id="badge"><circle cx="${C.x}" cy="${C.y}" r="${C.r}"/></clipPath>
    <filter id="glow" x="-50%" y="-50%" width="200%" height="200%"><feGaussianBlur stdDeviation="10"/></filter>
    <filter id="soft" x="-50%" y="-50%" width="200%" height="200%"><feGaussianBlur stdDeviation="3"/></filter>
  </defs>

  <rect width="400" height="400" fill="url(#field)"/>

  <!-- a halo behind the badge -->
  <circle cx="${C.x}" cy="${C.y}" r="${C.r + 6}" fill="#FFC93C" opacity="0.18" filter="url(#glow)"/>

  <g clip-path="url(#badge)">
    <!-- the sky: day in the upper left, night in the lower right -->
    <polygon points="0,0 400,0 0,400" fill="url(#day)"/>
    <polygon points="400,0 400,400 0,400" fill="url(#night)"/>
    <line x1="400" y1="0" x2="0" y2="400" stroke="#FFF3C4" stroke-width="2.5" opacity="0.55"/>

    <!-- day: the sun with rays, a small cloud -->
    <g transform="translate(106 122)">
      <circle r="40" fill="#FFE27A" opacity="0.55" filter="url(#glow)"/>
      ${Array.from({ length: 12 }, (_, i) => `<rect x="-3.5" y="-45" width="7" height="11" rx="3.5" fill="#FFD23F" transform="rotate(${i * 30})"/>`).join('\n      ')}
      <circle r="27" fill="url(#sun)" stroke="#C9740E" stroke-width="3"/>
    </g>
    <g transform="translate(80 182)">
      <path d="M-30,10 a14,14 0 0 1 6,-24 a18,18 0 0 1 32,-6 a13,13 0 0 1 22,12 a12,12 0 0 1 0,18 z" fill="#FFFFFF" stroke="#7FA9C8" stroke-width="2.5" stroke-linejoin="round"/>
    </g>

    <!-- night: a crescent moon, stars -->
    <g transform="translate(318 196)">
      <circle r="34" fill="#C9C4FF" opacity="0.35" filter="url(#glow)"/>
      <path d="M8,-26 A27,27 0 1 0 22,16 A21,21 0 1 1 8,-26 Z" fill="#F4F1FF" stroke="#8C86D8" stroke-width="2.5" stroke-linejoin="round"/>
    </g>
    ${sparkle(296, 138, 9)}
    ${sparkle(352, 252, 7)}
    ${sparkle(262, 268, 6)}
    <circle cx="340" cy="150" r="2.6" fill="#FFF7D6"/>
    <circle cx="282" cy="232" r="2.2" fill="#FFF7D6"/>
    <circle cx="364" cy="206" r="2.2" fill="#FFF7D6"/>
    <circle cx="324" cy="282" r="2.4" fill="#FFF7D6"/>

    <!-- the land: snowy peaks behind, then a dune on the left and hills with pines on the right -->
    <path d="M0,320 L52,262 L82,284 L122,232 L170,292 L230,300 L272,254 L304,276 L330,244 L400,310 L400,400 L0,400 Z" fill="url(#ridge)"/>
    <path d="M108,250 L122,232 L136,250 L129,246 L122,252 L115,246 Z" fill="#EAF2FF"/>
    <path d="M262,266 L272,254 L282,266 L276,263 L272,268 L267,263 Z" fill="#EAF2FF"/>
    <path d="M320,256 L330,244 L341,256 L335,253 L330,258 L325,253 Z" fill="#EAF2FF"/>
    <path d="M0,330 Q60,290 130,312 Q170,324 200,330 Q260,318 300,304 Q350,292 400,318 L400,400 L0,400 Z" fill="#14173A"/>
    ${pine(296, 310, 58, '#0B0D24')}
    ${pine(326, 312, 44, '#0B0D24')}
    ${pine(270, 318, 34, '#0B0D24')}
    <path d="M0,350 Q80,318 150,340 Q200,354 240,348 Q320,336 400,356 L400,400 L0,400 Z" fill="#0B0D24"/>
  </g>

  <!-- the badge rim -->
  <circle cx="${C.x}" cy="${C.y}" r="${C.r}" fill="none" stroke="#070915" stroke-width="10"/>
  <circle cx="${C.x}" cy="${C.y}" r="${C.r - 7}" fill="none" stroke="#FFD66B" stroke-width="2.5" opacity="0.7"/>

  <!-- the pin: shadow on the ground, glow, body, outline, shine -->
  <ellipse cx="${TIP.x}" cy="${TIP.y + 2}" rx="34" ry="8" fill="#000" opacity="0.45"/>
  <path d="${pinPath()}" fill="#FFC93C" opacity="0.55" filter="url(#glow)"/>
  <path d="${pinPath()}" fill="url(#gold)" stroke="#1A1206" stroke-width="9" stroke-linejoin="round"/>
  <path d="M${HEAD.x - 52},${HEAD.y - 26} A${HEAD.r - 10},${HEAD.r - 10} 0 0 1 ${HEAD.x - 14},${HEAD.y - 58}" fill="none" stroke="#FFFBE6" stroke-width="7" stroke-linecap="round" opacity="0.75"/>

  <!-- the eye in the pin's head -->
  <circle cx="${HEAD.x}" cy="${HEAD.y}" r="48" fill="url(#socket)" stroke="#1A1206" stroke-width="6"/>
  <path d="M${HEAD.x - 38},${HEAD.y} Q${HEAD.x},${HEAD.y - 40} ${HEAD.x + 38},${HEAD.y} Q${HEAD.x},${HEAD.y + 40} ${HEAD.x - 38},${HEAD.y} Z" fill="#FFF8E6" stroke="#0E0A1F" stroke-width="5" stroke-linejoin="round"/>
  <circle cx="${HEAD.x}" cy="${HEAD.y}" r="16" fill="url(#iris)" stroke="#0E0A1F" stroke-width="3"/>
  <circle cx="${HEAD.x}" cy="${HEAD.y}" r="7.5" fill="#06040E"/>
  <circle cx="${HEAD.x - 5}" cy="${HEAD.y - 6}" r="4" fill="#FFFFFF"/>
</svg>`;
fs.writeFileSync(path.join(ART, 'icon.svg'), svg);

// PNGs: the SVG in a page of exactly that size, screenshot by Edge headless
function render(size, out) {
  const html = path.join(os.tmpdir(), `waiaway-icon-${size}.html`);
  fs.writeFileSync(html, `<!doctype html><html><body style="margin:0;overflow:hidden;background:#060814">` +
    svg.replace('width="400" height="400"', `width="${size}" height="${size}"`) + `</body></html>`);
  if (fs.existsSync(out)) fs.unlinkSync(out);
  execFileSync(EDGE, ['--headless=new', '--disable-gpu', '--hide-scrollbars', '--force-device-scale-factor=1',
    '--user-data-dir=' + path.join(os.tmpdir(), 'waiaway-icon-edge'), `--window-size=${size},${size}`, `--screenshot=${out}`,
    'file:///' + html.replace(/\\/g, '/')], { stdio: 'ignore' });
  // Edge hands the work to another process and returns early: wait for the file
  for (let i = 0; i < 100 && !fs.existsSync(out); i++) Atomics.wait(new Int32Array(new SharedArrayBuffer(4)), 0, 0, 200);
  Atomics.wait(new Int32Array(new SharedArrayBuffer(4)), 0, 0, 500);
  fs.unlinkSync(html);
  console.log(out, fs.statSync(out).size, 'bytes');
}
for (const size of [512, 400]) render(size, path.join(ART, `icon-${size}.png`));
const small = process.argv.indexOf('--small');
if (small > 0 && process.argv[small + 1]) render(64, path.resolve(process.argv[small + 1]));
