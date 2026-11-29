// figma-legend-p74b.js - P7-4's last missing claim, folded into an existing line.
//
//   node tools/figma-cli.js script uzTHnydXGeZSmImS5k2cLv tools/figma-legend-p74b.js "P7-4"
//
// The legend already claims: the same ten merged features in SwiftUI (70 views, 23 folders), tokens from
// docs/06, icons matching Image(systemName:), and the tab bar as the design target. The one claim missing
// is the copy keys. There is no vertical room for a fourth paragraph - 10 px separate the block's last line
// from the next heading - so the claim is folded into the tokens sentence, which keeps the line count at
// one. A height check reverts the edit if it would wrap.
const APPLY = true;
const OLD = 'Colour, type, spacing, radius and elevation come from the same token list (docs/06) as the Figma variables.';
const NEW = 'Colour, type, spacing, radius and elevation come from the same token list (docs/06), and copy is keyed in L10n.swift for en and ar.';

const page = await figma.getNodeByIdAsync('83:2');
await figma.setCurrentPageAsync(page);
const sec = await figma.getNodeByIdAsync('524:2');
const legend = sec.children.find(n => n.type === 'FRAME' && /^DARK_188_/.test(n.name));
const para = legend.findAll(n => n.type === 'TEXT' && n.characters.trim() === OLD)[0];
if (!para) return { error: 'tokens sentence not found', candidates: legend.findAll(n => n.type === 'TEXT' && /token list/.test(n.characters)).map(t => t.characters.slice(0, 60)) };

const h0 = para.height, w0 = para.width;
if (APPLY) {
  await figma.loadFontAsync(para.fontName);
  para.characters = NEW;
}
const auto = para.textAutoResize;
para.textAutoResize = 'HEIGHT';
const wanted = para.height;
para.textAutoResize = auto;
para.resize(w0, h0);

const wrapped = wanted > h0 + 0.5;
if (APPLY && wrapped) {
  para.characters = OLD;
  return { reverted: true, reason: 'the longer sentence wraps to a second line', h0, wanted, chars: NEW.length };
}
return { applied: APPLY, box: Math.round(w0) + 'x' + Math.round(h0), wantedHeight: Math.round(wanted), wrapped, chars: NEW.length, text: para.characters };
