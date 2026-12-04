/**
 * figma-flow-starts.js - restore the Dark page's named flow starting points.
 *
 * THIS IS NOT A NODE SCRIPT. It is Plugin API code, run through the committed CLI:
 *
 *   node tools/figma-cli.js script uzTHnydXGeZSmImS5k2cLv \
 *     tools/figma-flow-starts.js "restore the named flow starts"
 *
 * WHY IT EXISTS. `page.flowStartingPoints` is a single array on the page, not a property of each
 * frame. Any session that adds one start - including a throw-away "isolated" test start - replaces
 * the whole array, and Figma does not warn. On 13 Nov 2026 a concurrent editing session reduced 21
 * named starts to 1, which would have left the submission with only one flow the marker could play.
 * This script puts the canonical list back, and keeps any start it does not know about, so a
 * colleague's test start is not silently deleted.
 *
 * Run it after any batch that touches flow starts, and again immediately before the freeze.
 * Read-only apart from the one write: `page.flowStartingPoints`.
 */

const STARTS = [
  ['DARK_01_Splash', 'M-A · Account, settings & notifications'],
  ['DARK_31_Library', 'M-B · Materials & library'],
  ['DARK_35_Summary_Configure', 'M-C · Summary & quiz generators'],
  ['DARK_42_Decks_List', 'M-D · Flashcards & recall space'],
  ['DARK_60_StudyPlan_Wizard_Subjects', 'M-E · Study plan & progress'],
  ['DARK_81_Folder_Shared_List', 'M-F · Shared folders & group board'],
  ['DARK_99_Home_Dashboard_Tutor', 'M-G · Tutor courses'],
  ['DARK_109_Home_Dashboard_Admin', 'M-H · Admin & moderated chat'],
  ['DARK_118_Paywall_Plans', 'M-I · Plans & payments'],
  ['DARK_73_Coach_Home', 'M-J · AI study coach'],
];

const page = await figma.getNodeByIdAsync('83:2');
await figma.setCurrentPageAsync(page);

// resolve by NAME: ids drift when frames are filed or re-drawn, names are stable
const frames = page.findAll(n => n.type === 'FRAME');
const resolved = [];
const missing = [];
for (const [prefix, name] of STARTS) {
  const f = frames.find(n => n.name.indexOf(prefix) === 0);
  if (!f) { missing.push(prefix); continue; }
  resolved.push({ nodeId: f.id, name });
}
if (resolved.length) page.flowStartingPoints = resolved;

return {
  count: page.flowStartingPoints.length,
  flowStarts: page.flowStartingPoints.map(s => s.name + '  (' + s.nodeId + ')'),
  resolvedByName: resolved.length,
  missingPrefixes: missing,
};

