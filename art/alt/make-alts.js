// Four alternative icon concepts for WAIAWAY ("Where Am I And Who Are You"), drawn as hand-written SVG and
// rendered with Edge headless, the same way as art/make-icon.js.
//   A  Compass of the Wilds - gold compass rose over four biome quadrants, eye in the centre, sun north, moon south
//   B  Hunter's Lens        - magnifying glass over a twilight land, a raptor head caught in a reticle
//   C  Spell icon           - square, beveled gold frame; a map with a glowing location rune, a beast's eye in the dark
//   D  Two Faces            - round medallion split down the middle: the world by day | a monster's half-face by night
//   node art/alt/make-alts.js        -> alt/X.svg, alt/X-512.png, alt/X-64.png for X in A..D, and alt/sheet.png
//   node art/alt/make-alts.js B      -> only concept B (and the sheet)
const fs = require('fs'), path = require('path'), os = require('os'), { execFileSync } = require('child_process');
const OUT = __dirname;
const EDGE = 'C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe';
const f = n => (+n).toFixed(1);
const rad = d => d * Math.PI / 180;

// ---------- shared pieces ----------
const GOLD = (id, x2 = 0.3, y2 = 1) => `<linearGradient id="${id}" x1="0" y1="0" x2="${x2}" y2="${y2}">
      <stop offset="0" stop-color="#FFF3B8"/><stop offset="0.3" stop-color="#FFCF4A"/>
      <stop offset="0.7" stop-color="#D88C12"/><stop offset="1" stop-color="#8A4E06"/></linearGradient>`;
const GOLD_REV = id => `<linearGradient id="${id}" x1="0" y1="0" x2="0.3" y2="1">
      <stop offset="0" stop-color="#7A4406"/><stop offset="0.45" stop-color="#C98210"/>
      <stop offset="1" stop-color="#FFE48A"/></linearGradient>`;
const FIELD = `<radialGradient id="field" cx="0.5" cy="0.45" r="0.75">
      <stop offset="0" stop-color="#232A52"/><stop offset="0.7" stop-color="#0D1128"/><stop offset="1" stop-color="#05060F"/></radialGradient>`;
const BLUR = (id, s) => `<filter id="${id}" x="-60%" y="-60%" width="220%" height="220%"><feGaussianBlur stdDeviation="${s}"/></filter>`;
const sparkle = (x, y, r, fill = '#FFF7D6') =>
  `<path d="M${x},${y - r} Q${x + r * 0.18},${y - r * 0.18} ${x + r},${y} Q${x + r * 0.18},${y + r * 0.18} ${x},${y + r} ` +
  `Q${x - r * 0.18},${y + r * 0.18} ${x - r},${y} Q${x - r * 0.18},${y - r * 0.18} ${x},${y - r} Z" fill="${fill}"/>`;
function pine(x, base, h, fill) {
  const w = h * 0.55, tiers = [[0, 1], [0.3, 0.78], [0.56, 0.55]];
  return tiers.map(([up, s]) => {
    const b = base - h * 0.1 - up * h * 0.9, top = b - h * 0.46 * s;
    return `<polygon points="${f(x - w * s / 2)},${f(b)} ${f(x)},${f(top)} ${f(x + w * s / 2)},${f(b)}" fill="${fill}"/>`;
  }).join('') + `<rect x="${f(x - h * 0.05)}" y="${f(base - h * 0.12)}" width="${f(h * 0.1)}" height="${f(h * 0.14)}" fill="${fill}"/>`;
}
// sun: glow, rays, disc
const sun = (x, y, r, rays = 12) => `<g transform="translate(${x} ${y})">
      <circle r="${r * 1.5}" fill="#FFE27A" opacity="0.55" filter="url(#glow)"/>
      ${Array.from({ length: rays }, (_, i) => `<path d="M${-r * 0.16},${-r * 1.18} L0,${-r * 1.62} L${r * 0.16},${-r * 1.18} Z" fill="#FFD23F" stroke="#B8650A" stroke-width="${r * 0.06}" stroke-linejoin="round" transform="rotate(${i * 360 / rays})"/>`).join('')}
      <circle r="${r}" fill="url(#sun)" stroke="#B8650A" stroke-width="${r * 0.1}"/>
      <circle cx="${-r * 0.3}" cy="${-r * 0.32}" r="${r * 0.28}" fill="#FFFFFF" opacity="0.55"/></g>`;
const SUN_GRAD = `<radialGradient id="sun" cx="0.4" cy="0.38" r="0.65">
      <stop offset="0" stop-color="#FFFBE0"/><stop offset="0.55" stop-color="#FFD94A"/><stop offset="1" stop-color="#FF9F1C"/></radialGradient>`;
// crescent moon of radius r, opening to the right-up
const moon = (x, y, r, rot = 0) => `<g transform="translate(${x} ${y}) rotate(${rot})">
      <circle r="${r * 1.4}" fill="#C9C4FF" opacity="0.4" filter="url(#glow)"/>
      <path d="M${f(r * 0.3)},${f(-r * 0.95)} A${r},${r} 0 1 0 ${f(r * 0.82)},${f(r * 0.57)} A${f(r * 0.78)},${f(r * 0.78)} 0 1 1 ${f(r * 0.3)},${f(-r * 0.95)} Z"
        fill="#F4F1FF" stroke="#7D76CF" stroke-width="${f(r * 0.1)}" stroke-linejoin="round"/></g>`;

// ================= A: Compass of the Wilds =================
function conceptA() {
  const cx = 256, cy = 262, RD = 178; // biome disc radius
  const quad = (a0) => { // quarter disc from angle a0 to a0+90 (svg angles, 0 = east, clockwise)
    const p = a => `${f(cx + RD * Math.cos(rad(a)))},${f(cy + RD * Math.sin(rad(a)))}`;
    return `M${cx},${cy} L${p(a0)} A${RD},${RD} 0 0 1 ${p(a0 + 90)} Z`;
  };
  // a compass point: from the centre out to length L at angle a, half-width w at the base; two facets
  const point = (a, L, w, light, dark) => {
    const c = Math.cos(rad(a)), s = Math.sin(rad(a)), tip = [cx + L * c, cy + L * s];
    const lft = [cx + w * Math.cos(rad(a - 90)), cy + w * Math.sin(rad(a - 90))];
    const rgt = [cx + w * Math.cos(rad(a + 90)), cy + w * Math.sin(rad(a + 90))];
    const P = q => `${f(q[0])},${f(q[1])}`;
    return `<polygon points="${cx},${cy} ${P(lft)} ${P(tip)}" fill="${light}"/>` +
      `<polygon points="${cx},${cy} ${P(tip)} ${P(rgt)}" fill="${dark}"/>` +
      `<polygon points="${P(lft)} ${P(tip)} ${P(rgt)} ${cx},${cy}" fill="none" stroke="#1A1206" stroke-width="5" stroke-linejoin="round"/>`;
  };
  return `<svg xmlns="http://www.w3.org/2000/svg" width="512" height="512" viewBox="0 0 512 512">
  <defs>
    ${FIELD}${SUN_GRAD}${GOLD('gold')}${GOLD_REV('goldrev')}
    ${BLUR('glow', 12)}${BLUR('soft', 5)}
    <linearGradient id="forest" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#9BE07A"/><stop offset="0.55" stop-color="#3E9A45"/><stop offset="1" stop-color="#1B5A2C"/></linearGradient>
    <linearGradient id="desert" x1="1" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#FFE7A0"/><stop offset="0.5" stop-color="#F4B54A"/><stop offset="1" stop-color="#C46E1E"/></linearGradient>
    <linearGradient id="haunt" x1="1" y1="1" x2="0" y2="0"><stop offset="0" stop-color="#3A1466"/><stop offset="0.5" stop-color="#6E3AAE"/><stop offset="1" stop-color="#2A0E4C"/></linearGradient>
    <linearGradient id="snow" x1="0" y1="1" x2="1" y2="0"><stop offset="0" stop-color="#FFFFFF"/><stop offset="0.45" stop-color="#BFE3FF"/><stop offset="1" stop-color="#4F8FD0"/></linearGradient>
    <radialGradient id="iris" cx="0.42" cy="0.38" r="0.7"><stop offset="0" stop-color="#B8FFFF"/><stop offset="0.5" stop-color="#22C3E0"/><stop offset="1" stop-color="#0A5E85"/></radialGradient>
    <radialGradient id="socket" cx="0.5" cy="0.35" r="0.65"><stop offset="0" stop-color="#2E3570"/><stop offset="1" stop-color="#0C0E26"/></radialGradient>
    <radialGradient id="vign" cx="0.5" cy="0.5" r="0.5"><stop offset="0.7" stop-color="#000" stop-opacity="0"/><stop offset="1" stop-color="#000" stop-opacity="0.55"/></radialGradient>
    <clipPath id="disc"><circle cx="${cx}" cy="${cy}" r="${RD}"/></clipPath>
    <clipPath id="qNW"><path d="${quad(180)}"/></clipPath><clipPath id="qNE"><path d="${quad(270)}"/></clipPath>
    <clipPath id="qSE"><path d="${quad(0)}"/></clipPath><clipPath id="qSW"><path d="${quad(90)}"/></clipPath>
  </defs>
  <rect width="512" height="512" fill="url(#field)"/>
  <circle cx="${cx}" cy="${cy}" r="${RD + 26}" fill="#FFC93C" opacity="0.22" filter="url(#glow)"/>

  <!-- the four biomes -->
  <g clip-path="url(#qNW)"><rect width="512" height="512" fill="url(#forest)"/>
    ${pine(96, 214, 60, '#1E5A2A')}${pine(126, 250, 84, '#14461F')}${pine(176, 256, 52, '#0F3A1A')}${pine(206, 136, 60, '#1E5A2A')}${pine(180, 112, 44, '#2A6E34')}
  </g>
  <g clip-path="url(#qNE)"><rect width="512" height="512" fill="url(#desert)"/>
    <path d="M256,230 Q320,170 440,196 L440,262 L256,262 Z" fill="#E09A36"/>
    <path d="M256,250 Q330,206 440,236 L440,262 L256,262 Z" fill="#C2701E"/>
    <path d="M402,224 L428,190 L454,224 Z" fill="#F2B860"/><path d="M428,190 L454,224 L436,224 Z" fill="#A04E10"/>
    <path d="M344,224 L384,172 L424,224 Z" fill="#FFD27A"/><path d="M384,172 L424,224 L396,224 Z" fill="#A04E10"/>
  </g>
  <g clip-path="url(#qSE)"><rect width="512" height="512" fill="url(#haunt)"/>
    <g transform="translate(-30 -34)"><path d="M392,420 C396,384 394,352 384,330 C394,338 404,334 408,316 C410,336 418,346 432,348 C420,360 414,384 418,420 Z" fill="#1A0830"/>
    <path d="M432,348 C442,340 446,328 446,314 M408,316 C402,304 402,294 410,286 M386,334 C376,326 368,316 366,304" stroke="#1A0830" stroke-width="7" stroke-linecap="round" fill="none"/></g>
    <path d="M276,440 L276,404 Q276,382 298,382 Q320,382 320,404 L320,440 Z" fill="#5A3A82" stroke="#1A0830" stroke-width="5"/>
    <path d="M298,392 L298,418 M288,402 L308,402" stroke="#1A0830" stroke-width="5" stroke-linecap="round"/>
    <circle cx="352" cy="410" r="14" fill="#B8FFB0" opacity="0.7" filter="url(#soft)"/><circle cx="352" cy="410" r="5" fill="#E8FFE0"/>
  </g>
  <g clip-path="url(#qSW)"><rect width="512" height="512" fill="url(#snow)"/>
    <path d="M78,330 L130,286 L156,308 L190,270 L256,340 L256,440 L60,440 Z" fill="#6E9CCF"/>
    <path d="M176,285 L190,270 L204,285 L196,282 L190,290 L184,282 Z M118,296 L130,286 L142,296 L136,294 L130,300 L124,294 Z" fill="#FFFFFF"/>
    <path d="M60,370 Q140,340 256,372 L256,440 L60,440 Z" fill="#EAF5FF"/>
  </g>
  <circle cx="${cx}" cy="${cy}" r="${RD}" fill="url(#vign)"/>
  <!-- seams between the quadrants -->
  <g stroke="#1A1206" stroke-width="3" opacity="0.6"><line x1="${cx}" y1="${cy - RD}" x2="${cx}" y2="${cy + RD}"/><line x1="${cx - RD}" y1="${cy}" x2="${cx + RD}" y2="${cy}"/></g>

  <!-- the compass rose: diagonal points behind, cardinal points in front -->
  <g filter="url(#soft)" opacity="0.6">${[0, 90, 180, 270].map(a => `<polygon points="${cx},${cy - 16} ${cx + 14},${cy} ${cx},${cy + 16} ${cx - 14},${cy}" fill="#000" transform="rotate(${a} ${cx} ${cy})"/>`).join('')}
    <path d="M${cx},${cy - 190} L${cx + 30},${cy} L${cx},${cy + 190} L${cx - 30},${cy} Z M${cx - 168},${cy} L${cx},${cy - 26} L${cx + 168},${cy} L${cx},${cy + 26} Z" fill="#000" transform="translate(4 6)"/></g>
  ${[45, 135, 225, 315].map(a => point(a, 118, 20, '#E9E2CF', '#9A8E78')).join('')}
  ${point(270, 198, 32, '#FFE48A', '#C9800E')}${point(90, 198, 32, '#FFE48A', '#C9800E')}
  ${point(0, 168, 28, '#FFE48A', '#C9800E')}${point(180, 168, 28, '#FFE48A', '#C9800E')}

  <!-- the ring -->
  <circle cx="${cx}" cy="${cy}" r="${RD + 14}" fill="none" stroke="#1A1206" stroke-width="34"/>
  <circle cx="${cx}" cy="${cy}" r="${RD + 14}" fill="none" stroke="url(#gold)" stroke-width="24"/>
  <circle cx="${cx}" cy="${cy}" r="${RD + 14}" fill="none" stroke="url(#goldrev)" stroke-width="8" opacity="0.7"/>
  ${Array.from({ length: 24 }, (_, i) => i % 6 === 0 ? '' : `<rect x="${cx - 2}" y="${cy - RD - 25}" width="4" height="${i % 3 === 0 ? 14 : 9}" fill="#5A3204" transform="rotate(${i * 15} ${cx} ${cy})"/>`).join('')}

  <!-- the eye in the middle -->
  <circle cx="${cx}" cy="${cy}" r="62" fill="#22D6FF" opacity="0.45" filter="url(#glow)"/>
  <circle cx="${cx}" cy="${cy}" r="50" fill="url(#socket)" stroke="#1A1206" stroke-width="12"/>
  <circle cx="${cx}" cy="${cy}" r="50" fill="none" stroke="url(#gold)" stroke-width="7"/>
  <path d="M${cx - 36},${cy} Q${cx},${cy - 38} ${cx + 36},${cy} Q${cx},${cy + 38} ${cx - 36},${cy} Z" fill="#FFF8E6" stroke="#0E0A1F" stroke-width="5" stroke-linejoin="round"/>
  <circle cx="${cx}" cy="${cy}" r="16" fill="url(#iris)" stroke="#0E0A1F" stroke-width="3"/>
  <circle cx="${cx}" cy="${cy}" r="7" fill="#06040E"/>
  <circle cx="${cx - 5}" cy="${cy - 6}" r="4" fill="#FFFFFF"/>

  <!-- sun at the north tip, moon at the south -->
  ${sun(cx, 56, 28)}
  <g transform="translate(${cx} 466)">
    <circle r="40" fill="#8F86FF" opacity="0.35" filter="url(#glow)"/>
    <circle r="31" fill="#1B1F5E" stroke="#1A1206" stroke-width="10"/><circle r="31" fill="none" stroke="url(#gold)" stroke-width="5"/>
  </g>
  ${moon(cx - 3, 466, 19, -30)}
  ${sparkle(cx + 18, 452, 5)}
</svg>`;
}

// ================= B: Hunter's Lens =================
function conceptB() {
  const lx = 230, ly = 222, LR = 158; // lens
  // the raptor head (facing left, eye at 250,196, jaws open), neck leaving the lens at the bottom right
  const head = `M380,440 C380,360 392,296 370,244 C356,208 332,182 296,170 C268,161 238,160 212,168
    C178,178 140,192 104,202 C90,206 88,220 100,224 L118,226 L232,236 L130,266
    C118,270 120,282 134,282 C180,284 226,276 252,280 C282,286 298,326 290,366 C286,396 282,420 278,440 Z`;
  // swept-back quills along the skull and neck
  const quills = [[270, 165, 300, 171, 334, 120], [304, 178, 334, 196, 380, 150], [338, 206, 358, 232, 410, 196], [360, 248, 372, 280, 420, 256]]
    .map(([x1, y1, x2, y2, tx, ty]) => `M${x1},${y1} Q${(x1 + tx) / 2 - 6},${(y1 + ty) / 2 - 4} ${tx},${ty} Q${(x2 + tx) / 2 - 2},${(y2 + ty) / 2 + 6} ${x2},${y2} Z`).join(' ');
  return `<svg xmlns="http://www.w3.org/2000/svg" width="512" height="512" viewBox="0 0 512 512">
  <defs>
    ${FIELD}${GOLD('gold')}${GOLD_REV('goldrev')}${BLUR('glow', 12)}${BLUR('soft', 4)}
    <linearGradient id="sky" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0.08" stop-color="#140F3C"/><stop offset="0.24" stop-color="#3E2672"/>
      <stop offset="0.4" stop-color="#B23E6E"/><stop offset="0.52" stop-color="#FF7E3A"/><stop offset="0.64" stop-color="#FFC266"/></linearGradient>
    <radialGradient id="sunset" cx="0.5" cy="0.5" r="0.5"><stop offset="0" stop-color="#FFFBE0"/><stop offset="0.6" stop-color="#FFE48A"/><stop offset="1" stop-color="#FFB04A"/></radialGradient>
    <linearGradient id="skin" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#2A1A36"/><stop offset="1" stop-color="#0E0814"/></linearGradient>
    <radialGradient id="eyeg" cx="0.45" cy="0.45" r="0.6"><stop offset="0" stop-color="#FFFFC0"/><stop offset="0.5" stop-color="#FFD02A"/><stop offset="1" stop-color="#E26A0A"/></radialGradient>
    <linearGradient id="leather" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#8A5530"/><stop offset="0.5" stop-color="#5A3218"/><stop offset="1" stop-color="#2A160A"/></linearGradient>
    <radialGradient id="glass" cx="0.35" cy="0.3" r="0.8"><stop offset="0" stop-color="#FFFFFF" stop-opacity="0.18"/><stop offset="0.6" stop-color="#FFFFFF" stop-opacity="0"/><stop offset="1" stop-color="#000" stop-opacity="0.45"/></radialGradient>
    <clipPath id="lens"><circle cx="${lx}" cy="${ly}" r="${LR}"/></clipPath>
  </defs>
  <rect width="512" height="512" fill="url(#field)"/>
  <circle cx="${lx}" cy="${ly}" r="${LR + 22}" fill="#FF9A4A" opacity="0.25" filter="url(#glow)"/>

  <!-- the handle, behind the rim -->
  <g transform="translate(${lx} ${ly}) rotate(45)">
    <rect x="176" y="-30" width="160" height="60" rx="14" fill="#000" opacity="0.5" filter="url(#soft)" transform="translate(4 8)"/>
    <rect x="214" y="-24" width="108" height="48" rx="20" fill="url(#leather)" stroke="#120A04" stroke-width="7"/>
    ${[234, 256, 278, 300].map(x => `<path d="M${x},-22 L${x + 12},22" stroke="#2A160A" stroke-width="5" opacity="0.8"/><path d="M${x + 3},-22 L${x + 15},22" stroke="#B07A4A" stroke-width="2" opacity="0.6"/>`).join('')}
    <rect x="170" y="-30" width="48" height="60" rx="8" fill="url(#gold)" stroke="#1A1206" stroke-width="7"/>
    <rect x="184" y="-30" width="8" height="60" fill="#8A4E06" opacity="0.7"/>
    <rect x="318" y="-28" width="30" height="56" rx="14" fill="url(#gold)" stroke="#1A1206" stroke-width="7"/>
  </g>

  <!-- the view through the lens -->
  <g clip-path="url(#lens)">
    <rect width="512" height="512" fill="url(#sky)"/>
    <circle cx="236" cy="300" r="120" fill="#FFB060" opacity="0.6" filter="url(#glow)"/>
    <circle cx="150" cy="140" r="58" fill="#FFE08A" opacity="0.7" filter="url(#glow)"/>
    <circle cx="150" cy="140" r="40" fill="url(#sunset)"/>
    ${sparkle(132, 112, 8)}${sparkle(318, 94, 6)}<circle cx="180" cy="86" r="2.5" fill="#FFF7D6"/><circle cx="240" cy="120" r="2" fill="#FFF7D6"/><circle cx="104" cy="160" r="2" fill="#FFF7D6"/>
    <path d="M60,318 L104,282 L134,300 L172,270 L214,306 L250,286 L400,330 L400,420 L60,420 Z" fill="#7A3260" opacity="0.9"/>
    <path d="M60,340 Q130,318 200,334 Q300,354 400,330 L400,420 L60,420 Z" fill="#2A1232"/>
    ${pine(104, 352, 50, '#14081C')}${pine(134, 346, 36, '#14081C')}
    <!-- the raptor: quills, body with an orange rim light, teeth, nostril, brow, eye -->
    <path d="${quills}" fill="#120A1A" stroke="#FF8F4A" stroke-width="4" stroke-linejoin="round"/>
    <path d="M110,224 L236,234 L128,268 Z" fill="#4A0A1A"/>
    <path d="${head}" fill="url(#skin)" stroke="#FF9A50" stroke-width="5" stroke-linejoin="round"/>
    <g fill="#3A2448" opacity="0.9"><path d="M300,196 Q322,214 318,250 Q306,226 292,208 Z"/><path d="M332,236 Q352,262 344,300 Q334,272 320,252 Z"/><path d="M344,292 Q362,318 354,356 Q344,330 330,310 Z"/></g>
    ${[[122, 225], [144, 227], [166, 229], [188, 231], [208, 233]].map(([x, y]) => `<path d="M${x},${y - 2} L${x + 7},${y + 14} L${x + 14},${y} Z" fill="#FFF3D6"/>`).join('')}
    ${[[142, 268], [166, 260], [190, 253]].map(([x, y]) => `<path d="M${x},${y + 2} L${x + 7},${y - 13} L${x + 14},${y - 2} Z" fill="#FFF3D6"/>`).join('')}
    <path d="M108,210 Q116,206 124,210" stroke="#FF9A50" stroke-width="3.5" fill="none" stroke-linecap="round"/>
    <path d="M218,186 Q252,164 292,178 L284,190 Q252,180 226,196 Z" fill="#3A2448"/>
    <circle cx="252" cy="198" r="26" fill="#FFB02A" opacity="0.85" filter="url(#soft)"/>
    <path d="M228,200 Q250,182 276,192 Q256,214 228,200 Z" fill="url(#eyeg)" stroke="#05030A" stroke-width="3.5" stroke-linejoin="round"/>
    <path d="M252,188 Q258,198 252,208 Q246,198 252,188 Z" fill="#05030A"/>
    <!-- the reticle on the eye -->
    <g stroke="#FF3A2E" fill="none" stroke-linecap="round">
      <circle cx="252" cy="198" r="60" stroke-width="12" opacity="0.3" filter="url(#soft)"/>
      <circle cx="252" cy="198" r="60" stroke-width="5"/>
      <path d="M252,120 L252,160 M252,236 L252,276 M174,198 L214,198 M290,198 L330,198" stroke-width="5"/>
    </g>
    <rect width="512" height="512" fill="url(#glass)"/>
  </g>

  <!-- the rim and the glass shine -->
  <circle cx="${lx}" cy="${ly}" r="${LR + 12}" fill="none" stroke="#1A1206" stroke-width="34"/>
  <circle cx="${lx}" cy="${ly}" r="${LR + 12}" fill="none" stroke="url(#gold)" stroke-width="24"/>
  <circle cx="${lx}" cy="${ly}" r="${LR + 12}" fill="none" stroke="url(#goldrev)" stroke-width="7" opacity="0.75"/>
  <path d="M${lx - 118},${ly - 50} A128,128 0 0 1 ${lx - 46},${ly - 120}" fill="none" stroke="#FFFFFF" stroke-width="12" stroke-linecap="round" opacity="0.45"/>
  <path d="M${lx - 126},${ly - 14} A132,132 0 0 1 ${lx - 122},${ly - 34}" fill="none" stroke="#FFFFFF" stroke-width="9" stroke-linecap="round" opacity="0.35"/>
</svg>`;
}

// ================= C: spell icon =================
function conceptC() {
  const I0 = 34, I1 = 478; // art area
  return `<svg xmlns="http://www.w3.org/2000/svg" width="512" height="512" viewBox="0 0 512 512">
  <defs>
    <linearGradient id="gold" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#FFE9A0"/><stop offset="0.25" stop-color="#D9A23A"/><stop offset="0.6" stop-color="#8A5612"/><stop offset="1" stop-color="#3E2204"/></linearGradient>
    ${BLUR('glow', 12)}${BLUR('soft', 5)}${BLUR('big', 30)}
    <linearGradient id="trees" gradientUnits="userSpaceOnUse" x1="34" y1="0" x2="478" y2="0"><stop offset="0" stop-color="#5A2A3A"/><stop offset="0.4" stop-color="#22122E"/><stop offset="1" stop-color="#08071A"/></linearGradient>
    <linearGradient id="bevel2" x1="1" y1="1" x2="0" y2="0"><stop offset="0" stop-color="#E8B850"/><stop offset="0.5" stop-color="#7A4A0E"/><stop offset="1" stop-color="#3A2004"/></linearGradient>
    <linearGradient id="bg" x1="0" y1="1" x2="1" y2="0">
      <stop offset="0" stop-color="#F6C46A"/><stop offset="0.3" stop-color="#9A5328"/><stop offset="0.55" stop-color="#3A1C44"/><stop offset="1" stop-color="#090A22"/></linearGradient>
    <linearGradient id="parch" x1="0" y1="0" x2="1" y2="0.4"><stop offset="0" stop-color="#FFF0C4"/><stop offset="0.5" stop-color="#E9C886"/><stop offset="1" stop-color="#B48A4C"/></linearGradient>
    <linearGradient id="roll" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#A27238"/><stop offset="0.45" stop-color="#FFE7AE"/><stop offset="1" stop-color="#8A5A26"/></linearGradient>
    <linearGradient id="shade" x1="0" y1="0" x2="1" y2="0"><stop offset="0.38" stop-color="#0A0820" stop-opacity="0"/><stop offset="0.85" stop-color="#0A0820" stop-opacity="0.78"/></linearGradient>
    <radialGradient id="iris" cx="0.45" cy="0.5" r="0.6"><stop offset="0" stop-color="#FFFFE0"/><stop offset="0.45" stop-color="#FFE03A"/><stop offset="0.85" stop-color="#FF8A14"/><stop offset="1" stop-color="#B83A06"/></radialGradient>
    <radialGradient id="rune" cx="0.5" cy="0.5" r="0.5"><stop offset="0" stop-color="#FFFFFF"/><stop offset="0.35" stop-color="#9BFFF0"/><stop offset="1" stop-color="#18B8C8" stop-opacity="0"/></radialGradient>
    <radialGradient id="vign" cx="0.5" cy="0.5" r="0.72"><stop offset="0.6" stop-color="#000" stop-opacity="0"/><stop offset="1" stop-color="#000" stop-opacity="0.6"/></radialGradient>
    <clipPath id="art"><rect x="${I0}" y="${I0}" width="${I1 - I0}" height="${I1 - I0}"/></clipPath>
  </defs>
  <!-- the frame -->
  <rect width="512" height="512" fill="#0C0804"/>
  <rect x="5" y="5" width="502" height="502" rx="14" fill="url(#gold)"/>
  <rect x="19" y="19" width="474" height="474" rx="8" fill="url(#bevel2)"/>
  <rect x="${I0 - 5}" y="${I0 - 5}" width="${I1 - I0 + 10}" height="${I1 - I0 + 10}" fill="#120A02"/>

  <g clip-path="url(#art)">
    <rect width="512" height="512" fill="url(#bg)"/>
    <!-- night: stars, a dark treeline -->
    ${sparkle(250, 70, 7)}${sparkle(452, 260, 6)}<circle cx="300" cy="56" r="2.5" fill="#FFF7D6"/><circle cx="452" cy="66" r="2.2" fill="#FFF7D6"/><circle cx="220" cy="120" r="2" fill="#FFF7D6"/>
    <ellipse cx="70" cy="250" rx="150" ry="90" fill="#FFB050" opacity="0.55" filter="url(#big)"/>
    ${[[44, 270, 70], [70, 262, 96], [98, 272, 64], [126, 258, 104], [156, 268, 74], [182, 256, 96], [212, 266, 70], [240, 254, 100], [270, 266, 78], [300, 252, 96], [330, 264, 72], [360, 252, 92], [392, 262, 76], [420, 250, 96], [452, 260, 80], [476, 250, 90]]
      .map(([x, b, h]) => pine(x, b + 30, h, 'url(#trees)')).join('')}
    <rect x="20" y="280" width="480" height="40" fill="#0A0920"/>
    <ellipse cx="420" cy="120" rx="190" ry="120" fill="#030208" opacity="0.92" filter="url(#big)"/>
    <ellipse cx="376" cy="146" rx="110" ry="60" fill="#FF8A1A" opacity="0.75" filter="url(#glow)"/>
    <path d="M278,150 Q352,86 462,116 Q410,214 278,150 Z" fill="url(#iris)" stroke="#05040C" stroke-width="7" stroke-linejoin="round"/>
    <path d="M372,106 Q391,142 372,182 Q353,142 372,106 Z" fill="#05040C"/>
    <circle cx="344" cy="130" r="8" fill="#FFFFFF" opacity="0.9"/>
    <path d="M262,118 Q352,56 478,84 L478,104 Q362,84 282,140 Z" fill="#05040C"/>
    <!-- the map, lying across the bottom -->
    <path d="M44,300 L440,262 L486,486 L20,486 Z" fill="#000" opacity="0.45" filter="url(#soft)"/>
    <path d="M60,292 L424,258 L468,478 L36,478 Z" fill="url(#parch)" stroke="#5A3A14" stroke-width="4" stroke-linejoin="round"/>
    <path d="M60,292 L36,478 L22,478 L48,290 Z" fill="url(#roll)" stroke="#5A3A14" stroke-width="3" stroke-linejoin="round"/>
    <g fill="none" stroke="#7A4E1E" stroke-linecap="round" stroke-linejoin="round" opacity="0.85">
      <path d="M300,272 Q290,330 336,360 Q380,388 372,478" stroke-width="5"/>
      <path d="M84,316 L102,296 L120,318 M116,322 L132,304 L150,324" stroke-width="5"/>
      <path d="M90,450 Q130,420 170,416 Q206,410 220,392" stroke-width="6" stroke-dasharray="2 14"/>
      <path d="M250,450 Q262,436 278,446 Q294,456 306,442" stroke-width="4"/>
    </g>
    <path d="M78,440 L92,454 M92,440 L78,454" stroke="#8A2A10" stroke-width="5" stroke-linecap="round"/>
    <!-- the location rune -->
    <ellipse cx="226" cy="372" rx="64" ry="36" fill="#22E0E0" opacity="0.6" filter="url(#glow)"/>
    <path d="M204,372 L220,230 L232,230 L248,372 Z" fill="#9BFFF0" opacity="0.22" filter="url(#glow)"/>
    <ellipse cx="226" cy="372" rx="42" ry="20" fill="none" stroke="#C8FFF6" stroke-width="5"/>
    <ellipse cx="226" cy="372" rx="58" ry="28" fill="none" stroke="#5BF0E6" stroke-width="3" stroke-dasharray="10 8" opacity="0.9"/>
    <circle cx="226" cy="372" r="40" fill="url(#rune)"/>
    <path d="M226,316 L240,356 L226,372 L212,356 Z" fill="#E8FFFB" stroke="#0E7A86" stroke-width="3" stroke-linejoin="round"/>
    <!-- the shadowed half, and a vignette -->
    <rect width="512" height="512" fill="url(#shade)"/>
    <rect x="${I0}" y="${I0}" width="${I1 - I0}" height="${I1 - I0}" fill="url(#vign)"/>
  </g>
  <rect x="${I0 - 2}" y="${I0 - 2}" width="${I1 - I0 + 4}" height="${I1 - I0 + 4}" fill="none" stroke="#000" stroke-width="5" opacity="0.8"/>
  <!-- corner studs -->
  ${[[19, 19], [493, 19], [19, 493], [493, 493]].map(([x, y]) => `<circle cx="${x}" cy="${y}" r="9" fill="url(#gold)" stroke="#2A1602" stroke-width="3"/><circle cx="${x - 2.5}" cy="${y - 2.5}" r="3" fill="#FFF3C4"/>`).join('')}
</svg>`;
}

// ================= D: Two Faces =================
function conceptD() {
  const cx = 256, cy = 256, RD = 184;
  return `<svg xmlns="http://www.w3.org/2000/svg" width="512" height="512" viewBox="0 0 512 512">
  <defs>
    ${FIELD}${SUN_GRAD}${GOLD('gold')}${GOLD_REV('goldrev')}${BLUR('glow', 12)}${BLUR('soft', 4)}
    <linearGradient id="day" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#2F8FE0"/><stop offset="0.45" stop-color="#8FD0F2"/><stop offset="0.62" stop-color="#FFE3A0"/></linearGradient>
    <linearGradient id="night" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#0A0C30"/><stop offset="0.6" stop-color="#2A1E6A"/><stop offset="1" stop-color="#4A2A80"/></linearGradient>
    <linearGradient id="skin" x1="1" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#8A7CD8"/><stop offset="0.35" stop-color="#4E4290"/><stop offset="1" stop-color="#1E173E"/></linearGradient>
    <linearGradient id="bone" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#FFFBEA"/><stop offset="0.6" stop-color="#E4D3A8"/><stop offset="1" stop-color="#A08858"/></linearGradient>
    <radialGradient id="eye" cx="0.5" cy="0.5" r="0.6"><stop offset="0" stop-color="#F8FFC8"/><stop offset="0.45" stop-color="#9CFF3A"/><stop offset="1" stop-color="#2E9A0A"/></radialGradient>
    <linearGradient id="gem" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#FFB0C8"/><stop offset="0.45" stop-color="#E0204A"/><stop offset="1" stop-color="#6A0418"/></linearGradient>
    <radialGradient id="vign" cx="0.5" cy="0.5" r="0.5"><stop offset="0.72" stop-color="#000" stop-opacity="0"/><stop offset="1" stop-color="#000" stop-opacity="0.5"/></radialGradient>
    <clipPath id="left"><rect x="0" y="0" width="${cx}" height="512"/></clipPath>
    <clipPath id="right"><rect x="${cx}" y="0" width="${512 - cx}" height="512"/></clipPath>
    <clipPath id="disc"><circle cx="${cx}" cy="${cy}" r="${RD}"/></clipPath>
  </defs>
  <rect width="512" height="512" fill="url(#field)"/>
  <circle cx="${cx}" cy="${cy}" r="${RD + 26}" fill="#FFC93C" opacity="0.2" filter="url(#glow)"/>

  <g clip-path="url(#disc)">
    <!-- left: the world by day -->
    <g clip-path="url(#left)">
      <rect width="512" height="512" fill="url(#day)"/>
      ${sun(150, 150, 30)}
      <path d="M60,300 L120,236 L150,262 L196,206 L256,272 L256,512 L60,512 Z" fill="#6A7FB0"/>
      <path d="M180,226 L196,206 L212,226 L204,222 L196,230 L188,222 Z" fill="#FFFFFF"/>
      <path d="M108,250 L120,236 L132,250 L126,247 L120,253 L114,247 Z" fill="#FFFFFF"/>
      <path d="M60,320 Q140,280 256,310 L256,512 L60,512 Z" fill="#5DB84A"/>
      <path d="M60,372 Q150,336 256,362 L256,512 L60,512 Z" fill="#2F7E34"/>
      ${pine(206, 318, 62, '#1D5A26')}${pine(232, 330, 46, '#1D5A26')}${pine(110, 370, 40, '#174A20')}
    </g>
    <!-- right: who are you, by night -->
    <g clip-path="url(#right)">
      <rect width="512" height="512" fill="url(#night)"/>
      ${sparkle(420, 200, 7)}${sparkle(300, 96, 5)}<circle cx="420" cy="140" r="2.4" fill="#FFF7D6"/><circle cx="430" cy="300" r="2.2" fill="#FFF7D6"/>
      ${moon(306, 118, 24, -20)}
      <!-- the ear and the horn -->
      <path d="M360,262 L436,226 Q420,262 368,302 Z" fill="url(#skin)" stroke="#1A0E26" stroke-width="6" stroke-linejoin="round"/>
      <path d="M372,268 L418,244 Q404,266 374,288 Z" fill="#1E173E"/>
      <path d="M304,192 C318,150 360,120 404,118 C420,118 436,124 446,134 C414,134 384,150 368,178 C362,190 356,204 352,214 Z" fill="url(#bone)" stroke="#1A0E26" stroke-width="6" stroke-linejoin="round"/>
      <path d="M330,180 Q336,172 344,176 M350,154 Q358,148 366,152 M376,138 Q384,134 392,138" stroke="#8A7048" stroke-width="4" fill="none" stroke-linecap="round"/>
      <!-- the half face -->
      <path d="M${cx},184 C300,182 340,196 362,228 C384,262 384,306 366,340 C346,378 300,402 ${cx},406 Z" fill="url(#skin)" stroke="#1A0E26" stroke-width="6" stroke-linejoin="round"/>
      <path d="M${cx},184 C300,182 340,196 362,228 C384,262 384,306 366,340" fill="none" stroke="#B8AEFF" stroke-width="4" opacity="0.7"/>
      <!-- brow, eye, nose, mouth, tusk -->
      <path d="M${cx},240 L352,222 L350,240 L${cx + 6},262 Z" fill="#150C28"/>
      <circle cx="312" cy="262" r="30" fill="#9CFF3A" opacity="0.55" filter="url(#glow)"/>
      <path d="M276,262 Q306,238 346,246 Q322,284 276,262 Z" fill="url(#eye)" stroke="#0A0614" stroke-width="5" stroke-linejoin="round"/>
      <path d="M312,244 Q319,258 312,274 Q305,258 312,244 Z" fill="#0A0614"/>
      <path d="M${cx},286 Q272,300 276,318" fill="none" stroke="#2A2050" stroke-width="5" stroke-linecap="round"/>
      <path d="M262,320 Q272,312 282,322" fill="none" stroke="#0A0614" stroke-width="6" stroke-linecap="round"/>
      <path d="M300,300 Q330,306 352,290" fill="none" stroke="#2A2050" stroke-width="5" stroke-linecap="round" opacity="0.8"/>
      <path d="M${cx},352 Q300,358 340,340 Q312,378 ${cx},378 Z" fill="#0A0614"/>
      ${[[262, 355], [280, 356], [298, 354]].map(([x, y]) => `<path d="M${x},${y} L${x + 7},${y + 9} L${x + 14},${y - 1} Z" fill="#FFF3D6"/>`).join('')}
      <path d="M314,372 C318,348 324,330 336,312 C340,334 338,356 328,378 Z" fill="url(#bone)" stroke="#1A0E26" stroke-width="5" stroke-linejoin="round"/>
    </g>
    <circle cx="${cx}" cy="${cy}" r="${RD}" fill="url(#vign)"/>
  </g>
  <!-- the seam -->
  <rect x="${cx - 6}" y="${cy - RD}" width="12" height="${RD * 2}" fill="url(#gold)" stroke="#1A1206" stroke-width="4"/>
  <!-- the ring -->
  <circle cx="${cx}" cy="${cy}" r="${RD + 14}" fill="none" stroke="#1A1206" stroke-width="36"/>
  <circle cx="${cx}" cy="${cy}" r="${RD + 14}" fill="none" stroke="url(#gold)" stroke-width="26"/>
  <circle cx="${cx}" cy="${cy}" r="${RD + 14}" fill="none" stroke="url(#goldrev)" stroke-width="8" opacity="0.7"/>
  ${[0, 180].map(a => `<g transform="rotate(${a} ${cx} ${cy})"><path d="M${cx},${cy - RD - 40} L${cx + 26},${cy - RD - 14} L${cx},${cy - RD + 12} L${cx - 26},${cy - RD - 14} Z" fill="url(#gold)" stroke="#1A1206" stroke-width="6" stroke-linejoin="round"/>
    <path d="M${cx},${cy - RD - 28} L${cx + 14},${cy - RD - 14} L${cx},${cy - RD} L${cx - 14},${cy - RD - 14} Z" fill="url(#gem)" stroke="#3A0210" stroke-width="3" stroke-linejoin="round"/>
    <path d="M${cx - 4},${cy - RD - 22} L${cx + 2},${cy - RD - 20} L${cx - 6},${cy - RD - 12} Z" fill="#FFFFFF" opacity="0.8"/></g>`).join('')}
</svg>`;
}

// ---------- rendering ----------
const CONCEPTS = { A: conceptA, B: conceptB, C: conceptC, D: conceptD };
const sleep = ms => Atomics.wait(new Int32Array(new SharedArrayBuffer(4)), 0, 0, ms);
function shoot(html, w, h, out) {
  const file = path.join(os.tmpdir(), `waiaway-alt-${process.pid}-${w}x${h}.html`);
  fs.writeFileSync(file, html);
  if (fs.existsSync(out)) fs.unlinkSync(out);
  execFileSync(EDGE, ['--headless=new', '--disable-gpu', '--hide-scrollbars', '--force-device-scale-factor=1',
    '--user-data-dir=' + path.join(os.tmpdir(), 'waiaway-alt-edge'), `--window-size=${w},${h}`, `--screenshot=${out}`,
    'file:///' + file.replace(/\\/g, '/')], { stdio: 'ignore' });
  for (let i = 0; i < 100 && !fs.existsSync(out); i++) sleep(200);
  sleep(500);
  fs.unlinkSync(file);
  console.log(path.basename(out), fs.statSync(out).size, 'bytes');
}
const page = (body, bg = '#000') => `<!doctype html><html><body style="margin:0;overflow:hidden;background:${bg}">${body}</body></html>`;
const sized = (svg, s) => svg.replace('width="512" height="512"', `width="${s}" height="${s}"`);
// ids made unique per concept so all four can sit inline in one page
const scoped = (k, svg) => svg.replace(/id="/g, `id="${k}-`).replace(/url\(#/g, `url(#${k}-`);

// make-alts2.js (concepts E-H) reuses the shared pieces and the renderer
module.exports = { f, rad, GOLD, GOLD_REV, FIELD, BLUR, sparkle, pine, sun, SUN_GRAD, moon, CONCEPTS, shoot, page, sized, scoped, EDGE };
if (require.main === module) {
const only = process.argv[2];
const svgs = {};
for (const [k, make] of Object.entries(CONCEPTS)) {
  svgs[k] = make();
  if (only && only !== k) continue;
  fs.writeFileSync(path.join(OUT, `${k}.svg`), svgs[k]);
  shoot(page(sized(svgs[k], 512)), 512, 512, path.join(OUT, `${k}-512.png`));
  shoot(page(sized(svgs[k], 64)), 64, 64, path.join(OUT, `${k}-64.png`));
}

// the contact sheet: 256px across the top, 64px and 24px underneath, A-D below that, on mid-grey
const G = 32, W = 4 * 256 + 5 * G, H = 440;
const cells = Object.keys(CONCEPTS).map((k, i) => {
  const x = G + i * (256 + G), s = n => sized(scoped(k + n, svgs[k]), n);
  return `<div style="position:absolute;left:${x}px;top:${G}px">${s(256)}</div>
    <div style="position:absolute;left:${x + 70}px;top:${G + 256 + 28}px">${s(64)}</div>
    <div style="position:absolute;left:${x + 154}px;top:${G + 256 + 28 + 20}px">${s(24)}</div>
    <div style="position:absolute;left:${x}px;width:256px;top:${H - 48}px;text-align:center;font:bold 22px Segoe UI,sans-serif;color:#E8E8E8">${k}</div>`;
}).join('');
shoot(page(cells, '#7A7A7A'), W, H, path.join(OUT, 'sheet.png'));
}
