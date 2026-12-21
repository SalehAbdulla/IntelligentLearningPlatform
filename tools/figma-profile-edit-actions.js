// figma-profile-edit-actions.js - verify DARK_17's Cancel and Save both dismiss to DARK_16.
//
// WHY
//   Save was wired (a 60x44 hit area plus the label) but Cancel had no reaction and no hit
//   area at all, so the only way out of the editor was one 60 pt target. Both actions now
//   return to `DARK_16_Profile_View` (85:285) with a 0.3 s push: the destination sits above
//   the editor on the canvas, so PUSH/TOP slides the editor down as the Profile comes in -
//   the iOS dismissal the screen's own copy promises ("Swipe-back is disabled - use Cancel
//   or Save.").
//
//   NOTE ON TRANSITIONS: this Figma API surface validates NODE actions against
//   DISSOLVE | SMART_ANIMATE | SCROLL_ANIMATE only, and the accepted PUSH shape is the one
//   the file already stores (direction + matchLayers + easing, and no preserveScrollPosition).
//   Directional slide-out is not writable here; PUSH is.
//
//   NOTE ON HIT AREAS: an unpainted layer is click-through, so the Cancel and Save targets
//   carry a single 1% white fill. This check asserts "invisible but painted", not "no fill",
//   because a zero-fill target would be unclickable.
//
//   node tools/figma-cli.js script uzTHnydXGeZSmImS5k2cLv tools/figma-profile-edit-actions.js "edit actions"
const out = [];
const TARGET = '85:285';
let failures = 0;

const page = await figma.getNodeByIdAsync('83:2');
await page.loadAsync();
await figma.setCurrentPageAsync(page);
const s = await figma.getNodeByIdAsync('85:339');   // DARK_17_Profile_Edit
const sb = s.absoluteBoundingBox;

function check(label, nodes, hit) {
  const problems = [];
  const hb = hit.absoluteBoundingBox;
  if (Math.round(hb.height) < 44) problems.push('hit only ' + Math.round(hb.height) + ' pt tall');
  // An unpainted layer is click-through in Figma, so the hit area needs a fill that is
  // invisible but present: one solid fill at 5% opacity or less.
  const paints = hit.fills.filter(f => f.visible !== false);
  const invisiblePaint = paints.length === 1 && paints[0].type === 'SOLID' && (paints[0].opacity || 1) <= 0.05;
  if (!paints.length) problems.push('hit area has no paint, so it is click-through');
  else if (!invisiblePaint) problems.push('hit area is visible (' + paints.length + ' fill(s), opacity ' + (paints[0].opacity || 1) + ')');
  if (hit.name.indexOf('Hit area') !== 0) problems.push('hit layer is not named Hit area');
  for (const n of nodes) {
    const a = (n.reactions || [])[0];
    if (!a || a.trigger.type !== 'ON_CLICK') { problems.push(n.name + ' has no On click'); continue; }
    const act = a.actions && a.actions[0];
    if (!act || act.destinationId !== TARGET) { problems.push(n.name + ' destination ' + (act ? act.destinationId : 'none')); continue; }
    if (!act.transition || act.transition.type !== 'PUSH') { problems.push(n.name + ' transition ' + (act.transition ? act.transition.type : 'none')); continue; }
    if (Math.abs((act.transition.duration || 0) - 0.3) > 0.05) problems.push(n.name + ' duration ' + act.transition.duration);
  }
  if (problems.length) { failures++; out.push('FAIL  ' + label + ' - ' + problems.join('; ')); return; }
  const a = nodes[0].reactions[0].actions[0];
  out.push('PASS  ' + label + ' -> ' + TARGET + ' ' + a.transition.type + '/' + a.transition.direction +
    ' ' + Math.round(a.transition.duration * 1000) + 'ms, hit ' + Math.round(hb.width) + 'x' + Math.round(hb.height) +
    ' @x' + Math.round(hb.x - sb.x) + ',y' + Math.round(hb.y - sb.y) + ', ' + nodes.length + ' nodes');
}

const cancelText = s.children.filter(n => n.type === 'TEXT' && n.characters === 'Cancel')[0];
const saveText = s.children.filter(n => n.type === 'TEXT' && n.characters === 'Save')[0];
const cancelHit = s.children.filter(n => n.name === 'Hit area · Cancel')[0];
const saveHit = s.children.filter(n => n.name === 'Hit area · Save')[0];

if (!cancelText || !cancelHit) { failures++; out.push('FAIL  Cancel button incomplete'); }
else check('Cancel', [cancelHit, cancelText], cancelHit);
if (!saveText || !saveHit) { failures++; out.push('FAIL  Save button incomplete'); }
else check('Save', [saveHit, saveText], saveHit);

out.push('SUMMARY actions=2 failures=' + failures);
return out.join('\n');
