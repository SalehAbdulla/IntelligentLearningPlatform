// figma-cover-counts.js - put the real counts on the cover.
//
//   node tools/figma-cli.js script uzTHnydXGeZSmImS5k2cLv tools/figma-cover-counts.js "cover counts"
//
// The cover is the first thing a marker sees, and it was still advertising the 24 October numbers.
// Measured on 13 Nov 2026: page `3 · Screens` holds 134 screens, page `6 · Dark Mode Variants` holds 191.
const FIXES = [
  ['1:2701', '134 high-fidelity screens, groups A–O'],
  ['1:2705', '124 greyscale wireframes'],
  ['1:2707', '191 dark-mode screen variants (P9-12)'],
];

const page = await figma.getNodeByIdAsync('0:1');
await figma.setCurrentPageAsync(page);
const out = [];
for (const [id, text] of FIXES) {
  const n = await figma.getNodeByIdAsync(id);
  if (!n || n.type !== 'TEXT') { out.push(id + ' MISSING'); continue; }
  await figma.loadFontAsync(n.fontName);
  const before = n.characters;
  const w = n.width;
  n.characters = text;
  out.push(id + ' | "' + before + '" -> "' + n.characters + '" | width ' + Math.round(w) + ' -> ' + Math.round(n.width));
}
return out;
