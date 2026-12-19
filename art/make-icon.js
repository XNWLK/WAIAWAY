// Draws WAIAWAY's icon (CurseForge avatar): concept E, the Compass Medallion - a gold compass medallion on a navy
// square, split down the middle into the world by day (left) and a monster's half-face by night (right), the long
// needles forming the seam; the hub is one eye, half a traveller's (blue), half the monster's (green slit); a sun
// badge west, a moon badge east, rubies north and south. The drawing lives in alt/make-alts2.js (conceptE), shared
// with make-minimap-icon.js. Writes art/icon.svg, then art/icon-512.png and art/icon-400.png with Edge headless.
// (The first icon, a pin badge, is archived in art/old/.)
//   node art/make-icon.js                  -> icon.svg, icon-512.png, icon-400.png
//   node art/make-icon.js --small out.png  -> also a 64px preview at out.png, to check it reads as a tiny avatar
const fs = require('fs'), path = require('path');
const { conceptE } = require('./alt/make-alts2.js');
const { shoot, page, sized } = require('./alt/make-alts.js');
const ART = __dirname;

const svg = conceptE();
fs.writeFileSync(path.join(ART, 'icon.svg'), svg);
const render = (size, out) => shoot(page(sized(svg, size), '#05060F'), size, size, out);
for (const size of [512, 400]) render(size, path.join(ART, `icon-${size}.png`));
const small = process.argv.indexOf('--small');
if (small > 0 && process.argv[small + 1]) render(64, path.resolve(process.argv[small + 1]));
