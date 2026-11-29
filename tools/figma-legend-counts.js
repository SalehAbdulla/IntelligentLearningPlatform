// figma-legend-counts.js - the declaration board must not contradict the file it declares.
//
//   node tools/figma-cli.js script uzTHnydXGeZSmImS5k2cLv tools/figma-legend-counts.js "legend counts"
//
// Two lines in DARK_188 were stale: the dark-theme row said "180 screens in 13 labelled feature blocks"
// (measured: 191 in 14) and the low-fi row said "one per built screen" (measured: 124 wireframes against
// 191 screens, so it is neither one per screen nor complete). Each replacement is height-checked and
// reverted if it would wrap onto a second line.
const FIXES = [
  ['the presentation theme: 180 screens in 13 labelled feature blocks',
    'the presentation theme: 191 screens in 14 labelled feature blocks'],
  ['one per built screen, the Phase 1 deliverable',
    '124 of them, one for every screen that existed in Phase 1'],
];

const page = await figma.getNodeByIdAsync('83:2');
await figma.setCurrentPageAsync(page);
const sec = await figma.getNodeByIdAsync('524:2');
const legend = sec.children.find(n => n.type === 'FRAME' && /^DARK_188_/.test(n.name));
const out = [];

for (const [from, to] of FIXES) {
  const t = legend.findAll(n => n.type === 'TEXT' && n.characters.indexOf(from) >= 0)[0];
  if (!t) { out.push('NOT FOUND: ' + from.slice(0, 40)); continue; }
  const before = t.characters, w = t.width, h = t.height;
  await figma.loadFontAsync(t.fontName);
  t.characters = before.replace(from, to);
  const auto = t.textAutoResize;
  t.textAutoResize = 'HEIGHT';
  const wanted = t.height;
  t.textAutoResize = auto;
  t.resize(w, h);
  if (wanted > h + 0.5) {
    t.characters = before;
    out.push('REVERTED (would wrap): ' + to.slice(0, 40));
    continue;
  }
  out.push('OK ' + Math.round(wanted) + 'px of ' + Math.round(h) + ': ' + t.characters.slice(0, 96));
}
return out;
