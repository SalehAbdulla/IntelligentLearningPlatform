// figma-legend-p74.js - add P7-4's two missing claims to the legend's Figma↔code paragraph.
//
//   node tools/figma-cli.js script uzTHnydXGeZSmImS5k2cLv tools/figma-legend-p74.js "P7-4"
//
// The paragraph already says the same ten features are implemented in SwiftUI, that tokens come from the
// same list, and that icons are vectors matching `Image(systemName:)`. Two claims were missing: that the
// copy is keyed, and that the tab bar is the design target. Both are verified, not asserted -
// `L10n.swift` keys the copy (`auth.signUp.submit` = "Create account", `quiz.title` = "Quizzes", 1 035
// lines of en/ar strings), and the app has no app-level `TabView` outside onboarding.
//
// GROWTH GUARD: this appends to an existing text node on a fixed-size board. If the taller paragraph would
// reach the nearest thing below it, the original text is restored and the script reports no room.
const APPLY = true;
const ANCHOR = 'Icons are vectors that match';
const ADD = ' Every string is the English value of a key in L10n.swift - auth.signUp.submit = "Create account", quiz.title = "Quizzes" - with Arabic held to the same keys, so copy changes in one place.'
  + ' The tab bar is the design target: the build reaches the same five roots from the Home dashboard rather than from a persistent bar.';

const page = await figma.getNodeByIdAsync('83:2');
await figma.setCurrentPageAsync(page);
const sec = await figma.getNodeByIdAsync('524:2');
const legend = sec.children.find(n => n.type === 'FRAME' && /^DARK_188_/.test(n.name));
if (!legend) return { error: 'legend not found' };

const para = legend.findAll(n => n.type === 'TEXT' && n.characters.indexOf(ANCHOR) === 0)[0];
if (!para) return { error: 'anchor paragraph not found', first: legend.findAll(n => n.type === 'TEXT').slice(0, 3).map(t => t.characters.slice(0, 40)) };
if (para.characters.indexOf('L10n.swift') >= 0) return { skipped: 'already added' };

const b = para.absoluteBoundingBox;
// anything below this paragraph in the same column sets the ceiling
let ceiling = legend.absoluteBoundingBox.y + legend.absoluteBoundingBox.height - 16;
for (const n of legend.findAll(x => x.type === 'TEXT' && x !== para)) {
  const nb = n.absoluteBoundingBox;
  if (!nb) continue;
  if (nb.y > b.y + b.height - 2) ceiling = Math.min(ceiling, nb.y);
}
const free = Math.round(ceiling - b.y - b.height);
const before = { w: Math.round(b.width), h: Math.round(b.height), y: Math.round(b.y), freeBelow: free, textLen: para.characters.length };

const old = para.characters;
if (APPLY) {
  await figma.loadFontAsync(para.fontName);
  para.characters = old + ADD;
}
const after = para.absoluteBoundingBox;
const grew = Math.round(after.height - b.height);
const overruns = after.y + after.height > ceiling - 4 || after.x + after.width > legend.absoluteBoundingBox.x + legend.absoluteBoundingBox.width - 16;

if (APPLY && overruns) {
  para.characters = old;
  return { reverted: true, before, grew, overruns, reason: 'would reach the next element' };
}
return { applied: APPLY, before, grew, after: { w: Math.round(after.width), h: Math.round(after.height) }, overruns, appended: ADD.length };
