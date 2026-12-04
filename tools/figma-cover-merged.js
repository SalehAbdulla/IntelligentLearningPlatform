// figma-cover-merged.js - D-19/D-20: name the ten merged features on the cover.
//
//   node tools/figma-cli.js script uzTHnydXGeZSmImS5k2cLv tools/figma-cover-merged.js "cover: M-A..M-J"
//
// D-19/D-20 wants the ten merged features written on the cover. They are on the legend board (DARK_188)
// but not the cover, so the decision is only half realised. Every cover line is fixed-width with
// HEIGHT auto-resize, so this appends to the dark-variants line and reverts if it would wrap.
const APPLY = true;
const FROM = '191 dark-mode screen variants (P9-12)';
const TO = '191 dark-mode screen variants (P9-12) · ten merged features M-A … M-J';

const page = await figma.getNodeByIdAsync('0:1');
await figma.setCurrentPageAsync(page);
const t = page.findAll(n => n.type === 'TEXT' && n.characters.trim() === FROM)[0];
if (!t) return { error: 'line not found' };

const h0 = t.height, w0 = t.width;
if (APPLY) {
  await figma.loadFontAsync(t.fontName);
  t.characters = TO;
}
const auto = t.textAutoResize;
t.textAutoResize = 'HEIGHT';
const wanted = t.height;
t.textAutoResize = auto;
t.resize(w0, h0);

if (APPLY && wanted > h0 + 0.5) {
  t.characters = FROM;
  return { reverted: true, reason: 'wraps to a second line', h0, wanted };
}
return { applied: APPLY, box: Math.round(w0) + 'x' + Math.round(h0), wantedHeight: Math.round(wanted), wrapped: wanted > h0 + 0.5, text: t.characters };
