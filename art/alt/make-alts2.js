// Round 2: four more icon concepts for WAIAWAY, each merging two of the round-1 ideas (make-alts.js, A-D).
//   E  Compass Medallion (A+D) - a compass medallion split into day world | night monster face; the hub is a split eye
//   F  Seeker's Lens     (B+A) - the magnifying glass shows the four-biome compass, a beast eye in a red reticle at its heart
//   G  Twilight Rift     (C+D) - square spell icon: day world | monster half-face by night, a glowing rune rift between them
//   H  Spell Compass     (C+A) - square spell icon: four biome quadrants with a compass rose and the eye, sun and moon studs
//   node art/alt/make-alts2.js      -> alt/X.svg, alt/X-512.png, alt/X-64.png for X in E..H, alt/sheet2.png, alt/sheet-all.png
//   node art/alt/make-alts2.js F    -> only concept F (and both sheets)
const fs = require('fs'), path = require('path');
const { f, rad, GOLD, GOLD_REV, FIELD, BLUR, sparkle, pine, sun, SUN_GRAD, moon, CONCEPTS: ROUND1, shoot, page, sized, scoped } = require('./make-alts.js');
const OUT = __dirname;

// ---------- shared round-2 pieces ----------
// the four biomes of concept A, drawn for a disc at (256,262) radius 178; `shape` 'pie' clips them to the disc's quarters,
// 'square' to four big quarter-planes (the caller clips the outside)
const BIOME_DEFS = (shape) => {
  const cx = 256, cy = 262, RD = 178;
  const p = a => `${f(cx + RD * Math.cos(rad(a)))},${f(cy + RD * Math.sin(rad(a)))}`;
  const pie = a0 => `<path d="M${cx},${cy} L${p(a0)} A${RD},${RD} 0 0 1 ${p(a0 + 90)} Z"/>`;
  const sq = (x, y) => `<rect x="${x < 0 ? -400 : cx}" y="${y < 0 ? -400 : cy}" width="${x < 0 ? cx + 400 : 400}" height="${y < 0 ? cy + 400 : 400}"/>`;
  const q = shape === 'pie' ? [pie(180), pie(270), pie(0), pie(90)] : [sq(-1, -1), sq(1, -1), sq(1, 1), sq(-1, 1)];
  return `
    <linearGradient id="forest" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#9BE07A"/><stop offset="0.55" stop-color="#3E9A45"/><stop offset="1" stop-color="#1B5A2C"/></linearGradient>
    <linearGradient id="desert" x1="1" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#FFE7A0"/><stop offset="0.5" stop-color="#F4B54A"/><stop offset="1" stop-color="#C46E1E"/></linearGradient>
    <linearGradient id="haunt" x1="1" y1="1" x2="0" y2="0"><stop offset="0" stop-color="#3A1466"/><stop offset="0.5" stop-color="#6E3AAE"/><stop offset="1" stop-color="#2A0E4C"/></linearGradient>
    <linearGradient id="snow" x1="0" y1="1" x2="1" y2="0"><stop offset="0" stop-color="#FFFFFF"/><stop offset="0.45" stop-color="#BFE3FF"/><stop offset="1" stop-color="#4F8FD0"/></linearGradient>
    <clipPath id="qNW">${q[0]}</clipPath><clipPath id="qNE">${q[1]}</clipPath><clipPath id="qSE">${q[2]}</clipPath><clipPath id="qSW">${q[3]}</clipPath>`;
};
// `extra` adds more scenery for the square version, whose corners reach further out than the disc
const BIOME_ART = (extra = false) => `
  <g clip-path="url(#qNW)"><rect x="-400" y="-400" width="1400" height="1400" fill="url(#forest)"/>
    ${extra ? pine(40, 150, 70, '#2A6E34') + pine(70, 98, 50, '#1E5A2A') + pine(150, 70, 54, '#1E5A2A') : ''}
    ${pine(96, 214, 60, '#1E5A2A')}${pine(126, 250, 84, '#14461F')}${pine(176, 256, 52, '#0F3A1A')}${pine(206, 136, 60, '#1E5A2A')}${pine(180, 112, 44, '#2A6E34')}
  </g>
  <g clip-path="url(#qNE)"><rect x="-400" y="-400" width="1400" height="1400" fill="url(#desert)"/>
    <path d="M256,230 Q320,170 500,196 L500,262 L256,262 Z" fill="#E09A36"/>
    <path d="M256,250 Q330,206 500,236 L500,262 L256,262 Z" fill="#C2701E"/>
    <path d="M402,224 L428,190 L454,224 Z" fill="#F2B860"/><path d="M428,190 L454,224 L436,224 Z" fill="#A04E10"/>
    <path d="M344,224 L384,172 L424,224 Z" fill="#FFD27A"/><path d="M384,172 L424,224 L396,224 Z" fill="#A04E10"/>
  </g>
  <g clip-path="url(#qSE)"><rect x="-400" y="-400" width="1400" height="1400" fill="url(#haunt)"/>
    <g transform="translate(-30 -34)"><path d="M392,420 C396,384 394,352 384,330 C394,338 404,334 408,316 C410,336 418,346 432,348 C420,360 414,384 418,420 Z" fill="#1A0830"/>
    <path d="M432,348 C442,340 446,328 446,314 M408,316 C402,304 402,294 410,286 M386,334 C376,326 368,316 366,304" stroke="#1A0830" stroke-width="7" stroke-linecap="round" fill="none"/></g>
    <path d="M276,440 L276,404 Q276,382 298,382 Q320,382 320,404 L320,440 Z" fill="#5A3A82" stroke="#1A0830" stroke-width="5"/>
    <path d="M298,392 L298,418 M288,402 L308,402" stroke="#1A0830" stroke-width="5" stroke-linecap="round"/>
    <circle cx="352" cy="410" r="14" fill="#B8FFB0" opacity="0.7" filter="url(#soft)"/><circle cx="352" cy="410" r="5" fill="#E8FFE0"/>
    ${extra ? `<path d="M256,470 Q360,440 520,462 L520,560 L256,560 Z" fill="#1A0830"/>` : ''}
  </g>
  <g clip-path="url(#qSW)"><rect x="-400" y="-400" width="1400" height="1400" fill="url(#snow)"/>
    <path d="M${extra ? -10 : 78},330 L${extra ? 40 : 78},310 L130,286 L156,308 L190,270 L256,340 L256,560 L-10,560 Z" fill="#6E9CCF"/>
    <path d="M176,285 L190,270 L204,285 L196,282 L190,290 L184,282 Z M118,296 L130,286 L142,296 L136,294 L130,300 L124,294 Z" fill="#FFFFFF"/>
    <path d="M-10,376 Q140,340 256,372 L256,560 L-10,560 Z" fill="#EAF5FF"/>
  </g>`;
// one compass point from (cx,cy) to length L at angle a, half-width w; light and dark facets, dark outline
const point = (cx, cy, a, L, w, light, dark, sw = 5) => {
  const c = Math.cos(rad(a)), s = Math.sin(rad(a)), tip = [cx + L * c, cy + L * s];
  const lft = [cx + w * Math.cos(rad(a - 90)), cy + w * Math.sin(rad(a - 90))];
  const rgt = [cx + w * Math.cos(rad(a + 90)), cy + w * Math.sin(rad(a + 90))];
  const P = q => `${f(q[0])},${f(q[1])}`;
  return `<polygon points="${cx},${cy} ${P(lft)} ${P(tip)}" fill="${light}"/>` +
    `<polygon points="${cx},${cy} ${P(tip)} ${P(rgt)}" fill="${dark}"/>` +
    `<polygon points="${P(lft)} ${P(tip)} ${P(rgt)} ${cx},${cy}" fill="none" stroke="#1A1206" stroke-width="${sw}" stroke-linejoin="round"/>`;
};
// a gold ring of radius r and width w, with an inner reversed bevel
const ring = (cx, cy, r, w) => `<circle cx="${cx}" cy="${cy}" r="${r}" fill="none" stroke="#1A1206" stroke-width="${w + 10}"/>
  <circle cx="${cx}" cy="${cy}" r="${r}" fill="none" stroke="url(#gold)" stroke-width="${w}"/>
  <circle cx="${cx}" cy="${cy}" r="${r}" fill="none" stroke="url(#goldrev)" stroke-width="${Math.round(w / 3)}" opacity="0.7"/>`;
// the square, beveled spell-icon frame of concept C; `art` is drawn clipped to the inner square
const C_FRAME_DEFS = `<linearGradient id="fgold" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#FFE9A0"/><stop offset="0.25" stop-color="#D9A23A"/><stop offset="0.6" stop-color="#8A5612"/><stop offset="1" stop-color="#3E2204"/></linearGradient>
    <linearGradient id="bevel2" x1="1" y1="1" x2="0" y2="0"><stop offset="0" stop-color="#E8B850"/><stop offset="0.5" stop-color="#7A4A0E"/><stop offset="1" stop-color="#3A2004"/></linearGradient>
    <radialGradient id="fvign" cx="0.5" cy="0.5" r="0.72"><stop offset="0.6" stop-color="#000" stop-opacity="0"/><stop offset="1" stop-color="#000" stop-opacity="0.6"/></radialGradient>
    <clipPath id="art"><rect x="34" y="34" width="444" height="444"/></clipPath>`;
const C_FRAME = (art, studs = true) => `
  <rect width="512" height="512" fill="#0C0804"/>
  <rect x="5" y="5" width="502" height="502" rx="14" fill="url(#fgold)"/>
  <rect x="19" y="19" width="474" height="474" rx="8" fill="url(#bevel2)"/>
  <rect x="29" y="29" width="454" height="454" fill="#120A02"/>
  <g clip-path="url(#art)">${art}
    <rect x="34" y="34" width="444" height="444" fill="url(#fvign)"/></g>
  <rect x="32" y="32" width="448" height="448" fill="none" stroke="#000" stroke-width="5" opacity="0.8"/>
  ${studs ? [[19, 19], [493, 19], [19, 493], [493, 493]].map(([x, y]) => `<circle cx="${x}" cy="${y}" r="9" fill="url(#fgold)" stroke="#2A1602" stroke-width="3"/><circle cx="${x - 2.5}" cy="${y - 2.5}" r="3" fill="#FFF3C4"/>`).join('') : ''}`;
// the day world (for a left half): sky, mountains, meadow, pines
const DAY_DEFS = `<linearGradient id="day" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#2F8FE0"/><stop offset="0.45" stop-color="#8FD0F2"/><stop offset="0.62" stop-color="#FFE3A0"/></linearGradient>
    <linearGradient id="night" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#0A0C30"/><stop offset="0.6" stop-color="#2A1E6A"/><stop offset="1" stop-color="#4A2A80"/></linearGradient>
    <linearGradient id="skin" x1="1" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#8A7CD8"/><stop offset="0.35" stop-color="#4E4290"/><stop offset="1" stop-color="#1E173E"/></linearGradient>
    <linearGradient id="bone" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#FFFBEA"/><stop offset="0.6" stop-color="#E4D3A8"/><stop offset="1" stop-color="#A08858"/></linearGradient>
    <radialGradient id="geye" cx="0.5" cy="0.5" r="0.6"><stop offset="0" stop-color="#F8FFC8"/><stop offset="0.45" stop-color="#9CFF3A"/><stop offset="1" stop-color="#2E9A0A"/></radialGradient>`;
const cloud = (x, y, s, o = 0.9) => `<g transform="translate(${x} ${y}) scale(${s})" opacity="${o}"><path d="M-40,10 Q-44,-8 -24,-10 Q-18,-30 4,-24 Q18,-38 32,-20 Q50,-18 46,2 Q48,12 36,12 L-34,12 Q-42,12 -40,10 Z" fill="#FFFFFF"/><path d="M-36,10 L40,10 Q30,4 20,8 Q4,2 -10,8 Q-24,4 -36,10 Z" fill="#CFE6F6"/></g>`;
// the monster's half-face, right of the seam x0, its eye 56 units right of the seam at height ey;
// a dark brow, ear, horn, tusk and teeth; `s` scales it
const halfFace = (x0, ey, { eye = true, s = 1 } = {}) => {
  const T = `translate(${x0} ${ey}) scale(${s})`; // local space: x from 0 (the seam) right, y relative to the eye
  return `<g transform="${T}">
    <path d="M104,6 L190,-34 Q174,8 112,48 Z" fill="url(#skin)" stroke="#1A0E26" stroke-width="6" stroke-linejoin="round"/>
    <path d="M116,12 L166,-14 Q152,10 118,34 Z" fill="#1E173E"/>
    <path d="M48,-70 C62,-112 104,-142 148,-144 C164,-144 180,-138 190,-128 C158,-128 128,-112 112,-84 C106,-72 100,-58 96,-48 Z" fill="url(#bone)" stroke="#1A0E26" stroke-width="6" stroke-linejoin="round"/>
    <path d="M74,-82 Q80,-90 88,-86 M94,-108 Q102,-114 110,-110 M120,-124 Q128,-128 136,-124" stroke="#8A7048" stroke-width="4" fill="none" stroke-linecap="round"/>
    <path d="M0,-78 C44,-80 84,-66 106,-34 C128,0 128,44 110,78 C90,116 44,140 0,144 Z" fill="url(#skin)" stroke="#1A0E26" stroke-width="6" stroke-linejoin="round"/>
    <path d="M0,-78 C44,-80 84,-66 106,-34 C128,0 128,44 110,78" fill="none" stroke="#B8AEFF" stroke-width="4" opacity="0.7"/>
    ${eye ? `<path d="M0,-22 L96,-40 L94,-22 L6,0 Z" fill="#150C28"/>
    <circle cx="56" cy="0" r="30" fill="#9CFF3A" opacity="0.55" filter="url(#glow)"/>
    <path d="M20,0 Q50,-24 90,-16 Q66,22 20,0 Z" fill="url(#geye)" stroke="#0A0614" stroke-width="5" stroke-linejoin="round"/>
    <path d="M56,-18 Q63,-4 56,12 Q49,-4 56,-18 Z" fill="#0A0614"/>` : ''}
    <path d="M0,24 Q16,38 20,56" fill="none" stroke="#2A2050" stroke-width="5" stroke-linecap="round"/>
    <path d="M44,38 Q74,44 96,28" fill="none" stroke="#2A2050" stroke-width="5" stroke-linecap="round" opacity="0.8"/>
    <path d="M0,90 Q44,96 84,78 Q56,116 0,116 Z" fill="#0A0614"/>
    ${[[6, 93], [24, 94], [42, 92]].map(([x, y]) => `<path d="M${x},${y} L${x + 7},${y + 9} L${x + 14},${y - 1} Z" fill="#FFF3D6"/>`).join('')}
    <path d="M58,110 C62,86 68,68 80,50 C84,72 82,94 72,116 Z" fill="url(#bone)" stroke="#1A0E26" stroke-width="5" stroke-linejoin="round"/>
  </g>`;
};

// ================= E: Compass Medallion (A + D) =================
// E is WAIAWAY's icon: art/make-icon.js draws it as is (the defaults), art/make-minimap-icon.js with options
// for a small round texture:
//   bg      the navy square and the gold halo        stars   the stars in the night sky
//   clouds  2 both clouds, 1 the big one, 0 none      ticks   the compass ticks on the ring
//   badges  the sun, moon and rubies on the ring      hub     scale of the eye hub around the centre
//   needle  width factor for the compass needles      eye     scale of the eye inside its socket
//                                                     view    radius of a round view around the centre: the
//                                                             viewBox is cropped to it and everything clipped to it
function conceptE({ bg = true, stars = true, clouds = 2, ticks = true, badges = true, hub = 1, needle = 1, eye = 1, view = 0 } = {}) {
  const cx = 256, cy = 256, RD = 176;
  const nw = w => +(w * needle).toFixed(2);
  const vb = view ? `${cx - view} ${cy - view} ${2 * view} ${2 * view}` : '0 0 512 512';
  const art = `${bg ? `<rect width="512" height="512" fill="url(#field)"/>
  <circle cx="${cx}" cy="${cy}" r="${RD + 30}" fill="#FFC93C" opacity="0.2" filter="url(#glow)"/>` : ''}

  <g clip-path="url(#disc)">
    <g clip-path="url(#left)">
      <rect width="512" height="512" fill="url(#day)"/>
      ${clouds > 0 ? cloud(186, 150, 0.9) : ''}${clouds > 1 ? cloud(132, 196, 0.55, 0.85) : ''}
      <path d="M60,300 L110,246 L140,270 L190,212 L256,284 L256,512 L60,512 Z" fill="#6A7FB0"/>
      <path d="M176,229 L190,212 L204,229 L197,226 L190,234 L183,226 Z M98,259 L110,246 L122,259 L116,256 L110,262 L104,256 Z" fill="#FFFFFF"/>
      <path d="M60,326 Q140,290 256,318 L256,512 L60,512 Z" fill="#5DB84A"/>
      <path d="M60,378 Q150,346 256,370 L256,512 L60,512 Z" fill="#2F7E34"/>
      ${pine(118, 336, 58, '#1D5A26')}${pine(146, 346, 40, '#1D5A26')}${pine(214, 404, 56, '#174A20')}
    </g>
    <g clip-path="url(#right)">
      <rect width="512" height="512" fill="url(#night)"/>
      ${stars ? `${sparkle(410, 300, 6)}${sparkle(296, 112, 5)}<circle cx="430" cy="200" r="2.4" fill="#FFF7D6"/><circle cx="330" cy="96" r="2" fill="#FFF7D6"/>` : ''}
      ${halfFace(cx, cy - 6, { eye: false })}
      <circle cx="${cx + 40}" cy="${cy}" r="46" fill="#9CFF3A" opacity="0.35" filter="url(#glow)"/>
      <!-- the monster's angry brow, leaning on the hub -->
      <path d="M${cx + 40},${cy - 40} L${cx + 112},${cy - 62} L${cx + 110},${cy - 42} L${cx + 50},${cy - 18} Z" fill="#150C28"/>
    </g>
    <circle cx="${cx}" cy="${cy}" r="${RD}" fill="url(#vign)"/>
  </g>

  <!-- the compass: long N/S needles form the seam, short E/W ones -->
  <g filter="url(#soft)" opacity="0.55"><path d="M${cx},${cy - 170} L${cx + nw(26)},${cy} L${cx},${cy + 170} L${cx - nw(26)},${cy} Z M${cx - 116},${cy} L${cx},${cy - nw(16)} L${cx + 116},${cy} L${cx},${cy + nw(16)} Z" fill="#000" transform="translate(4 6)"/></g>
  ${point(cx, cy, 180, 112, nw(16), '#FFE48A', '#C9800E')}${point(cx, cy, 0, 112, nw(16), '#E9E2CF', '#9A8E78')}
  ${point(cx, cy, 270, 172, nw(28), '#FFE48A', '#C9800E')}${point(cx, cy, 90, 172, nw(28), '#FFE48A', '#C9800E')}

  <!-- the ring with compass ticks -->
  ${ring(cx, cy, RD + 14, 26)}
  ${ticks ? Array.from({ length: 24 }, (_, i) => i % 6 === 0 ? '' : `<rect x="${cx - 2}" y="${cy - RD - 25}" width="4" height="${i % 3 === 0 ? 14 : 9}" fill="#5A3204" transform="rotate(${i * 15} ${cx} ${cy})"/>`).join('') : ''}

  <!-- the hub: one eye, half a traveller's (blue), half the monster's (green, slit) -->
  <g${hub === 1 ? '' : ` transform="translate(${cx} ${cy}) scale(${hub}) translate(${-cx} ${-cy})"`}>
  <circle cx="${cx}" cy="${cy}" r="64" fill="#7CFFB0" opacity="0.4" filter="url(#glow)"/>
  <circle cx="${cx}" cy="${cy}" r="52" fill="url(#socket)" stroke="#1A1206" stroke-width="12"/>
  <circle cx="${cx}" cy="${cy}" r="52" fill="none" stroke="url(#gold)" stroke-width="7"/>
  <g${eye === 1 ? '' : ` transform="translate(${cx} ${cy}) scale(${eye}) translate(${-cx} ${-cy})"`}>
  <g clip-path="url(#almond)">
    <rect x="${cx - 40}" y="${cy - 40}" width="40" height="80" fill="#FFF8E6"/>
    <rect x="${cx}" y="${cy - 40}" width="40" height="80" fill="url(#geye)"/>
    <g clip-path="url(#left)"><circle cx="${cx}" cy="${cy}" r="17" fill="url(#iris)" stroke="#0E0A1F" stroke-width="3"/><circle cx="${cx}" cy="${cy}" r="7.5" fill="#06040E"/></g>
    <g clip-path="url(#right)"><path d="M${cx},${cy - 22} Q${cx + 9},${cy} ${cx},${cy + 22} Z" fill="#06040E"/></g>
  </g>
  <path d="M${cx - 38},${cy} Q${cx},${cy - 36} ${cx + 38},${cy} Q${cx},${cy + 36} ${cx - 38},${cy} Z" fill="none" stroke="#0E0A1F" stroke-width="5" stroke-linejoin="round"/>
  <circle cx="${cx - 7}" cy="${cy - 7}" r="4" fill="#FFFFFF"/>
  </g>
  </g>
${badges ? `
  <!-- badges on the ring: sun west, moon east, ruby north and south -->
  ${sun(cx - RD - 14, cy, 24, 10)}
  <g transform="translate(${cx + RD + 14} ${cy})"><circle r="40" fill="#8F86FF" opacity="0.4" filter="url(#glow)"/>
    <circle r="30" fill="#1B1F5E" stroke="#1A1206" stroke-width="10"/><circle r="30" fill="none" stroke="url(#gold)" stroke-width="5"/></g>
  ${moon(cx + RD + 11, cy, 18, -30)}
  ${[0, 180].map(a => `<g transform="rotate(${a} ${cx} ${cy})"><path d="M${cx},${cy - RD - 42} L${cx + 24},${cy - RD - 16} L${cx},${cy - RD + 8} L${cx - 24},${cy - RD - 16} Z" fill="url(#gold)" stroke="#1A1206" stroke-width="6" stroke-linejoin="round"/>
    <path d="M${cx},${cy - RD - 30} L${cx + 12},${cy - RD - 16} L${cx},${cy - RD - 2} L${cx - 12},${cy - RD - 16} Z" fill="#E0204A" stroke="#3A0210" stroke-width="3" stroke-linejoin="round"/>
    <path d="M${cx - 4},${cy - RD - 24} L${cx + 2},${cy - RD - 22} L${cx - 6},${cy - RD - 14} Z" fill="#FFFFFF" opacity="0.8"/></g>`).join('')}` : ''}`;
  return `<svg xmlns="http://www.w3.org/2000/svg" width="512" height="512" viewBox="${vb}">
  <defs>
    ${FIELD}${SUN_GRAD}${GOLD('gold')}${GOLD_REV('goldrev')}${BLUR('glow', 12)}${BLUR('soft', 4)}${DAY_DEFS}
    <radialGradient id="iris" cx="0.42" cy="0.38" r="0.7"><stop offset="0" stop-color="#B8FFFF"/><stop offset="0.5" stop-color="#22C3E0"/><stop offset="1" stop-color="#0A5E85"/></radialGradient>
    <radialGradient id="socket" cx="0.5" cy="0.35" r="0.65"><stop offset="0" stop-color="#2E3570"/><stop offset="1" stop-color="#0C0E26"/></radialGradient>
    <radialGradient id="vign" cx="0.5" cy="0.5" r="0.5"><stop offset="0.72" stop-color="#000" stop-opacity="0"/><stop offset="1" stop-color="#000" stop-opacity="0.5"/></radialGradient>
    <clipPath id="left"><rect x="0" y="0" width="${cx}" height="512"/></clipPath>
    <clipPath id="right"><rect x="${cx}" y="0" width="${512 - cx}" height="512"/></clipPath>
    <clipPath id="disc"><circle cx="${cx}" cy="${cy}" r="${RD}"/></clipPath>
    <clipPath id="almond"><path d="M${cx - 38},${cy} Q${cx},${cy - 36} ${cx + 38},${cy} Q${cx},${cy + 36} ${cx - 38},${cy} Z"/></clipPath>${view ? `
    <clipPath id="view"><circle cx="${cx}" cy="${cy}" r="${view}"/></clipPath>` : ''}
  </defs>
  ${view ? `<g clip-path="url(#view)">${art}</g>` : art}
</svg>`;
}

// ================= F: Seeker's Lens (B + A) =================
function conceptF() {
  const lx = 226, ly = 222, LR = 160, s = LR / 178;
  const T = `translate(${f(lx - 256 * s)} ${f(ly - 262 * s)}) scale(${f(s * 1000) / 1000})`; // A's disc space -> the lens
  const cx = 256, cy = 262;
  return `<svg xmlns="http://www.w3.org/2000/svg" width="512" height="512" viewBox="0 0 512 512">
  <defs>
    ${FIELD}${GOLD('gold')}${GOLD_REV('goldrev')}${BLUR('glow', 12)}${BLUR('soft', 4)}${BIOME_DEFS('pie')}
    <linearGradient id="leather" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#8A5530"/><stop offset="0.5" stop-color="#5A3218"/><stop offset="1" stop-color="#2A160A"/></linearGradient>
    <radialGradient id="glass" cx="0.35" cy="0.3" r="0.8"><stop offset="0" stop-color="#FFFFFF" stop-opacity="0.2"/><stop offset="0.6" stop-color="#FFFFFF" stop-opacity="0"/><stop offset="1" stop-color="#000" stop-opacity="0.5"/></radialGradient>
    <radialGradient id="beye" cx="0.45" cy="0.45" r="0.6"><stop offset="0" stop-color="#FFFFC0"/><stop offset="0.5" stop-color="#FFD02A"/><stop offset="1" stop-color="#E26A0A"/></radialGradient>
    <radialGradient id="socket" cx="0.5" cy="0.35" r="0.65"><stop offset="0" stop-color="#3A1C2A"/><stop offset="1" stop-color="#0C0610"/></radialGradient>
    <clipPath id="lens"><circle cx="${lx}" cy="${ly}" r="${LR}"/></clipPath>
  </defs>
  <rect width="512" height="512" fill="url(#field)"/>
  <circle cx="${lx}" cy="${ly}" r="${LR + 24}" fill="#FFC93C" opacity="0.22" filter="url(#glow)"/>

  <!-- the handle -->
  <g transform="translate(${lx} ${ly}) rotate(45)">
    <rect x="176" y="-30" width="160" height="60" rx="14" fill="#000" opacity="0.5" filter="url(#soft)" transform="translate(4 8)"/>
    <rect x="214" y="-24" width="108" height="48" rx="20" fill="url(#leather)" stroke="#120A04" stroke-width="7"/>
    ${[234, 256, 278, 300].map(x => `<path d="M${x},-22 L${x + 12},22" stroke="#2A160A" stroke-width="5" opacity="0.8"/><path d="M${x + 3},-22 L${x + 15},22" stroke="#B07A4A" stroke-width="2" opacity="0.6"/>`).join('')}
    <rect x="170" y="-30" width="48" height="60" rx="8" fill="url(#gold)" stroke="#1A1206" stroke-width="7"/>
    <rect x="184" y="-30" width="8" height="60" fill="#8A4E06" opacity="0.7"/>
    <rect x="318" y="-28" width="30" height="56" rx="14" fill="url(#gold)" stroke="#1A1206" stroke-width="7"/>
  </g>

  <!-- the view through the lens: the four biomes, the compass, and the beast's eye in the crosshairs -->
  <g clip-path="url(#lens)">
    <g transform="${T}">
      ${BIOME_ART(true)}
      <g stroke="#1A1206" stroke-width="3" opacity="0.55"><line x1="${cx}" y1="0" x2="${cx}" y2="520"/><line x1="0" y1="${cy}" x2="520" y2="${cy}"/></g>
      <g filter="url(#soft)" opacity="0.55"><path d="M${cx},${cy - 160} L${cx + 26},${cy} L${cx},${cy + 160} L${cx - 26},${cy} Z M${cx - 160},${cy} L${cx},${cy - 26} L${cx + 160},${cy} L${cx},${cy + 26} Z" fill="#000" transform="translate(4 6)"/></g>
      ${[270, 90, 0, 180].map(a => point(cx, cy, a, 164, 26, '#FFE48A', '#C9800E', 6)).join('')}
      <!-- red reticle on the diagonals -->
      <g stroke="#FF3A2E" fill="none" stroke-linecap="round">
        <circle cx="${cx}" cy="${cy}" r="84" stroke-width="14" opacity="0.35" filter="url(#soft)"/>
        <circle cx="${cx}" cy="${cy}" r="84" stroke-width="6"/>
        ${[45, 135, 225, 315].map(a => `<path d="M${f(cx + 70 * Math.cos(rad(a)))},${f(cy + 70 * Math.sin(rad(a)))} L${f(cx + 110 * Math.cos(rad(a)))},${f(cy + 110 * Math.sin(rad(a)))}" stroke-width="7"/>`).join('')}
      </g>
      <!-- the beast's eye -->
      <circle cx="${cx}" cy="${cy}" r="62" fill="#FFB02A" opacity="0.5" filter="url(#glow)"/>
      <circle cx="${cx}" cy="${cy}" r="50" fill="url(#socket)" stroke="#1A1206" stroke-width="12"/>
      <circle cx="${cx}" cy="${cy}" r="50" fill="none" stroke="url(#gold)" stroke-width="7"/>
      <path d="M${cx - 38},${cy + 2} Q${cx - 4},${cy - 34} ${cx + 38},${cy - 6} Q${cx + 4},${cy + 32} ${cx - 38},${cy + 2} Z" fill="url(#beye)" stroke="#05030A" stroke-width="5" stroke-linejoin="round"/>
      <path d="M${cx},${cy - 24} Q${cx + 9},${cy - 2} ${cx},${cy + 20} Q${cx - 9},${cy - 2} ${cx},${cy - 24} Z" fill="#05030A"/>
      <circle cx="${cx - 14}" cy="${cy - 8}" r="4.5" fill="#FFFFFF" opacity="0.9"/>
      <path d="M${cx - 44},${cy - 14} Q${cx - 4},${cy - 50} ${cx + 44},${cy - 22} L${cx + 40},${cy - 12} Q${cx - 4},${cy - 38} ${cx - 40},${cy - 6} Z" fill="#05030A"/>
    </g>
    <rect width="512" height="512" fill="url(#glass)"/>
  </g>

  <!-- the rim and the glass shine -->
  ${ring(lx, ly, LR + 12, 24)}
  ${Array.from({ length: 24 }, (_, i) => i % 6 === 0 ? '' : `<rect x="${lx - 2}" y="${ly - LR - 23}" width="4" height="${i % 3 === 0 ? 13 : 8}" fill="#5A3204" transform="rotate(${i * 15} ${lx} ${ly})"/>`).join('')}
  <path d="M${lx - 120},${ly - 52} A130,130 0 0 1 ${lx - 48},${ly - 122}" fill="none" stroke="#FFFFFF" stroke-width="12" stroke-linecap="round" opacity="0.45"/>
  <path d="M${lx - 128},${ly - 14} A134,134 0 0 1 ${lx - 124},${ly - 34}" fill="none" stroke="#FFFFFF" stroke-width="9" stroke-linecap="round" opacity="0.35"/>
</svg>`;
}

// ================= G: Twilight Rift (C + D) =================
function conceptG() {
  const sx = 256; // the seam
  return `<svg xmlns="http://www.w3.org/2000/svg" width="512" height="512" viewBox="0 0 512 512">
  <defs>
    ${C_FRAME_DEFS}${SUN_GRAD}${BLUR('glow', 12)}${BLUR('soft', 5)}${BLUR('big', 26)}${DAY_DEFS}
    <linearGradient id="rift" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#22E0E0" stop-opacity="0"/><stop offset="0.5" stop-color="#9BFFF0"/><stop offset="1" stop-color="#22E0E0" stop-opacity="0"/></linearGradient>
    <radialGradient id="rune" cx="0.5" cy="0.5" r="0.5"><stop offset="0" stop-color="#FFFFFF"/><stop offset="0.35" stop-color="#9BFFF0"/><stop offset="1" stop-color="#18B8C8" stop-opacity="0"/></radialGradient>
    <clipPath id="left"><rect x="0" y="0" width="${sx}" height="512"/></clipPath>
    <clipPath id="right"><rect x="${sx}" y="0" width="${512 - sx}" height="512"/></clipPath>
  </defs>
  ${C_FRAME(`
    <g clip-path="url(#left)">
      <rect width="512" height="512" fill="url(#day)"/>
      ${sun(118, 116, 34)}
      ${cloud(206, 150, 0.85)}
      <path d="M20,290 L84,214 L120,244 L184,168 L262,262 L262,512 L20,512 Z" fill="#6A7FB0"/>
      <path d="M166,190 L184,168 L202,190 L193,186 L184,196 L175,186 Z M70,231 L84,214 L98,231 L91,227 L84,235 L77,227 Z" fill="#FFFFFF"/>
      <path d="M20,312 Q140,270 262,306 L262,512 L20,512 Z" fill="#5DB84A"/>
      <path d="M20,384 Q150,340 262,366 L262,512 L20,512 Z" fill="#2F7E34"/>
      ${pine(70, 344, 74, '#1D5A26')}${pine(108, 334, 56, '#1D5A26')}${pine(200, 324, 64, '#1D5A26')}${pine(150, 430, 64, '#174A20')}
    </g>
    <g clip-path="url(#right)">
      <rect width="512" height="512" fill="url(#night)"/>
      ${sparkle(450, 300, 7)}${sparkle(300, 70, 6)}<circle cx="456" cy="200" r="2.6" fill="#FFF7D6"/><circle cx="350" cy="58" r="2.2" fill="#FFF7D6"/><circle cx="460" cy="380" r="2.2" fill="#FFF7D6"/>
      ${moon(312, 76, 24, -20)}
      ${halfFace(sx, 238, { s: 1.32 })}
    </g>
    <!-- the rift where day meets night, and the location rune at its foot -->
    <rect x="${sx - 30}" y="0" width="60" height="512" fill="url(#rift)" opacity="0.55" filter="url(#soft)"/>
    <path d="M${sx},34 L${sx + 5},120 L${sx - 4},200 L${sx + 4},290 L${sx - 3},370 L${sx},440" stroke="#22E0E0" stroke-width="14" fill="none" opacity="0.6" filter="url(#soft)"/>
    <path d="M${sx},34 L${sx + 5},120 L${sx - 4},200 L${sx + 4},290 L${sx - 3},370 L${sx},440" stroke="#E8FFFB" stroke-width="5" fill="none" stroke-linejoin="round"/>
    <ellipse cx="${sx}" cy="436" rx="80" ry="34" fill="#22E0E0" opacity="0.6" filter="url(#glow)"/>
    <ellipse cx="${sx}" cy="436" rx="52" ry="20" fill="none" stroke="#C8FFF6" stroke-width="5"/>
    <ellipse cx="${sx}" cy="436" rx="70" ry="28" fill="none" stroke="#5BF0E6" stroke-width="3" stroke-dasharray="10 8" opacity="0.9"/>
    <circle cx="${sx}" cy="436" r="44" fill="url(#rune)"/>
    <path d="M${sx},372 L${sx + 16},418 L${sx},436 L${sx - 16},418 Z" fill="#E8FFFB" stroke="#0E7A86" stroke-width="3" stroke-linejoin="round"/>`)}
</svg>`;
}

// ================= H: Spell Compass (C + A) =================
function conceptH() {
  const cx = 256, cy = 256, k = 1.3; // A's biome disc, scaled up so the quadrants fill the square
  const T = `translate(${f(cx - 256 * k)} ${f(cy - 262 * k)}) scale(${k})`;
  return `<svg xmlns="http://www.w3.org/2000/svg" width="512" height="512" viewBox="0 0 512 512">
  <defs>
    ${C_FRAME_DEFS}${SUN_GRAD}${GOLD('gold')}${GOLD_REV('goldrev')}${BLUR('glow', 12)}${BLUR('soft', 5)}${BIOME_DEFS('square')}
    <radialGradient id="iris" cx="0.42" cy="0.38" r="0.7"><stop offset="0" stop-color="#B8FFFF"/><stop offset="0.5" stop-color="#22C3E0"/><stop offset="1" stop-color="#0A5E85"/></radialGradient>
    <radialGradient id="socket" cx="0.5" cy="0.35" r="0.65"><stop offset="0" stop-color="#2E3570"/><stop offset="1" stop-color="#0C0E26"/></radialGradient>
    <radialGradient id="dark" cx="0.5" cy="0.5" r="0.5"><stop offset="0" stop-color="#000" stop-opacity="0"/><stop offset="0.75" stop-color="#000" stop-opacity="0.05"/><stop offset="1" stop-color="#000" stop-opacity="0.45"/></radialGradient>
  </defs>
  ${C_FRAME(`
    <g transform="${T}">${BIOME_ART(true)}</g>
    <rect x="34" y="34" width="444" height="444" fill="url(#dark)"/>
    <g stroke="#1A1206" stroke-width="4" opacity="0.6"><line x1="${cx}" y1="0" x2="${cx}" y2="512"/><line x1="0" y1="${cy}" x2="512" y2="${cy}"/></g>
    <!-- the dial ring -->
    ${ring(cx, cy, 150, 16)}
    ${Array.from({ length: 24 }, (_, i) => i % 6 === 0 ? '' : `<rect x="${cx - 2}" y="${cy - 158}" width="4" height="${i % 3 === 0 ? 12 : 8}" fill="#5A3204" transform="rotate(${i * 15} ${cx} ${cy})"/>`).join('')}
    <!-- the rose -->
    <g filter="url(#soft)" opacity="0.6"><path d="M${cx},${cy - 214} L${cx + 34},${cy} L${cx},${cy + 214} L${cx - 34},${cy} Z M${cx - 214},${cy} L${cx},${cy - 34} L${cx + 214},${cy} L${cx},${cy + 34} Z" fill="#000" transform="translate(5 7)"/></g>
    ${[45, 135, 225, 315].map(a => point(cx, cy, a, 130, 22, '#E9E2CF', '#9A8E78')).join('')}
    ${[270, 90, 0, 180].map(a => point(cx, cy, a, 206, 34, '#FFE48A', '#C9800E', 6)).join('')}
    <!-- the eye -->
    <circle cx="${cx}" cy="${cy}" r="68" fill="#22D6FF" opacity="0.45" filter="url(#glow)"/>
    <circle cx="${cx}" cy="${cy}" r="56" fill="url(#socket)" stroke="#1A1206" stroke-width="12"/>
    <circle cx="${cx}" cy="${cy}" r="56" fill="none" stroke="url(#gold)" stroke-width="8"/>
    <path d="M${cx - 40},${cy} Q${cx},${cy - 42} ${cx + 40},${cy} Q${cx},${cy + 42} ${cx - 40},${cy} Z" fill="#FFF8E6" stroke="#0E0A1F" stroke-width="5" stroke-linejoin="round"/>
    <circle cx="${cx}" cy="${cy}" r="18" fill="url(#iris)" stroke="#0E0A1F" stroke-width="3"/>
    <circle cx="${cx}" cy="${cy}" r="8" fill="#06040E"/>
    <circle cx="${cx - 6}" cy="${cy - 7}" r="4.5" fill="#FFFFFF"/>`, false)}
  <!-- sun and moon studs in the top corners of the frame, plain studs below -->
  ${sun(52, 52, 22, 10)}
  <g transform="translate(460 52)"><circle r="36" fill="#8F86FF" opacity="0.45" filter="url(#glow)"/>
    <circle r="27" fill="#1B1F5E" stroke="#1A1206" stroke-width="9"/><circle r="27" fill="none" stroke="url(#gold)" stroke-width="5"/></g>
  ${moon(457, 52, 16, -30)}
  ${[[19, 493], [493, 493]].map(([x, y]) => `<circle cx="${x}" cy="${y}" r="9" fill="url(#fgold)" stroke="#2A1602" stroke-width="3"/><circle cx="${x - 2.5}" cy="${y - 2.5}" r="3" fill="#FFF3C4"/>`).join('')}
</svg>`;
}

// ---------- rendering ----------
const CONCEPTS = { E: conceptE, F: conceptF, G: conceptG, H: conceptH };
// art/make-icon.js and art/make-minimap-icon.js draw WAIAWAY's icon with conceptE
module.exports = { conceptE, CONCEPTS };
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
const label = (x, y, w, k, size = 22) => `<div style="position:absolute;left:${x}px;width:${w}px;top:${y}px;text-align:center;font:bold ${size}px Segoe UI,sans-serif;color:#E8E8E8">${k}</div>`;

// sheet2: E-H at 256px, 64px and 24px underneath, letters below (same layout as sheet.png)
{
  const G = 32, W = 4 * 256 + 5 * G, H = 440;
  const cells = Object.keys(CONCEPTS).map((k, i) => {
    const x = G + i * (256 + G), s = n => sized(scoped(k + n, svgs[k]), n);
    return `<div style="position:absolute;left:${x}px;top:${G}px">${s(256)}</div>
      <div style="position:absolute;left:${x + 70}px;top:${G + 256 + 28}px">${s(64)}</div>
      <div style="position:absolute;left:${x + 154}px;top:${G + 256 + 28 + 20}px">${s(24)}</div>
      ${label(x, H - 48, 256, k)}`;
  }).join('');
  shoot(page(cells, '#7A7A7A'), W, H, path.join(OUT, 'sheet2.png'));
}
// sheet-all: A-H at 200px in two rows, each with its 24px version and letter underneath
{
  const all = { ...Object.fromEntries(Object.entries(ROUND1).map(([k, m]) => [k, m()])), ...svgs };
  const G = 28, S = 200, RH = S + 24 + 64, W = 4 * S + 5 * G, H = 2 * RH + G;
  const cells = Object.keys(all).map((k, i) => {
    const x = G + (i % 4) * (S + G), y = G + Math.floor(i / 4) * RH, s = n => sized(scoped(k + 'a' + n, all[k]), n);
    return `<div style="position:absolute;left:${x}px;top:${y}px">${s(S)}</div>
      <div style="position:absolute;left:${x + S / 2 - 12}px;top:${y + S + 12}px">${s(24)}</div>
      ${label(x, y + S + 40, S, k, 20)}`;
  }).join('');
  shoot(page(cells, '#7A7A7A'), W, H, path.join(OUT, 'sheet-all.png'));
}
}
