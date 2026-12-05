// figma-signup-consent-toggle.js - make the consent checkbox on "Create your account" a real toggle.
//
//   node tools/figma-cli.js script uzTHnydXGeZSmImS5k2cLv tools/figma-signup-consent-toggle.js "consent toggle"
//
// WHAT WAS MEASURED (14 Nov 2026) on DARK_05 (`85:2`):
//
//  · `Consent checkbox` (`1488:78`) was a 20x20 `#0A84FF` rectangle and `Consent tick` (`1488:79`) was the
//    literal character "✓" in a text layer. Neither carried a reaction, so the row was inert - and the tick
//    was a glyph, which the file's own rule forbids.
//  · The reusable component already existed: `B2 / Checkbox` (`1525:19`), variants `State=Unchecked`
//    (`1525:14`) and `State=Checked` (`1525:16`), 22x22, with a white check after the fix earlier today.
//    It had no interactions of its own, and nothing on the sign-up screen was an instance of it.
//
// WHAT THIS DOES:
//  1. makes the component set interactive: each variant carries `ON_CLICK -> CHANGE_TO` the other variant,
//     on the frame, the box and the check, so any instance toggles with no per-screen wiring. That is the
//     same action the study chips use (`1575:147 -> 1575:150`);
//  2. grows the variants from 22x22 to **44x44 with the 22 pt box centred** (11 pt of padding on every
//     side), so the tap target is the whole 44 pt square rather than the 22 pt box. `CHANGE_TO` must not
//     change the instance's size when it swaps, and a variant whose own frame is 44 cannot;
//  3. replaces the rectangle and the "✓" text with one instance of `State=Checked` - the state the screen
//     was drawn in - at (13, 545), which puts the 22 pt box back at exactly (24, 556), the old position.
//     The instance carries the same `ON_CLICK -> State=Unchecked` so the interaction is visible on the
//     layer itself as well as inherited from the component;
//  4. shifts the four component rows below the checkbox on the BATCH 2 board by 26 pt, because the set is
//     now 44 tall instead of 22 and the goal-chip label sat 2 pt inside the old footprint.
//
// Geometry is checked, not assumed: the box's offset inside the instance must be (11, 11), the check's
// (16, 17), and the box's absolute position must equal the old rectangle's.
//
// Idempotent: variants already 44 are not resized again, board rows are shifted only on the resize pass,
// and an existing "Checkbox · Consent" instance is re-checked instead of duplicated.
const APPLY = true;

const PAGE = '83:2';
const SIGNUP = '85:2';
const SET = '1525:19';
const UNCHECKED = '1525:14';
const CHECKED = '1525:16';
const OLD_RECT = '1488:78';
const OLD_TICK = '1488:79';
const HIT = 44;
const BOX = 22;
const INSTANCE_NAME = 'Checkbox \u00b7 Consent';
const BOARD_ROWS = ['1534:14', '1534:13', '1575:154', '1575:146', '1575:155', '1575:153'];
const SHIFT = 26;

const out = { component: [], board: [], screen: [], verified: [], alreadyDone: [], problems: [] };

const page = await figma.getNodeByIdAsync(PAGE);
await figma.setCurrentPageAsync(page);
const unchecked = await figma.getNodeByIdAsync(UNCHECKED);
const checked = await figma.getNodeByIdAsync(CHECKED);
const set = await figma.getNodeByIdAsync(SET);
if (!unchecked || !checked || !set) return { error: 'B2 / Checkbox set or variants missing' };

// MARK: 1. the variants become 44x44 with the box centred

function centreChildren(variant) {
  for (const c of variant.children) {
    c.constraints = { horizontal: 'CENTER', vertical: 'CENTER' };
  }
}

if (Math.round(unchecked.height) === HIT && Math.round(checked.height) === HIT) {
  out.alreadyDone.push('variants are already 44x44');
} else if (APPLY) {
  for (const v of [unchecked, checked]) {
    centreChildren(v);
    v.resize(HIT, HIT);
    for (const c of v.children) {
      const w = Math.round(c.width), h = Math.round(c.height);
      c.x = Math.round((HIT - w) / 2);
      c.y = Math.round((HIT - h) / 2);
    }
  }
  checked.x = HIT + 16;                       // 60, so the two 44 pt variants do not overlap
  set.resize(HIT * 2 + 16, HIT);
  out.component.push('set ' + Math.round(set.width) + 'x' + Math.round(set.height) + ', Unchecked 0,0, Checked ' + Math.round(checked.x) + ',0');

  for (const id of BOARD_ROWS) {
    const n = await figma.getNodeByIdAsync(id);
    if (!n) { out.problems.push('board row ' + id + ' missing'); continue; }
    n.y = Math.round(n.y + SHIFT);
    out.board.push(id + ' "' + n.name.slice(0, 26) + '" -> y ' + Math.round(n.y));
  }
}

// MARK: 2. the variants toggle each other

const chip = await figma.getNodeByIdAsync('1575:147');
const template = JSON.parse(JSON.stringify(chip.reactions[0]));

function toggleReaction(destinationId) {
  const r = JSON.parse(JSON.stringify(template));
  for (const a of r.actions || []) a.destinationId = destinationId;
  if (r.action) r.action.destinationId = destinationId;
  if (r.trigger) r.trigger.type = 'ON_CLICK';
  return r;
}

for (const [variant, destination, label] of [[unchecked, CHECKED, 'Unchecked'], [checked, UNCHECKED, 'Checked']]) {
  const layers = [variant, ...variant.children];
  for (const layer of layers) {
    const current = ((layer.reactions || [])[0] || {}).actions || [];
    if (current.length && current[0].navigation === 'CHANGE_TO' && current[0].destinationId === destination) {
      out.alreadyDone.push(label + ' ' + layer.name + ' already toggles');
      continue;
    }
    if (!APPLY) { out.component.push(label + ' ' + layer.name + ' WOULD toggle'); continue; }
    try {
      layer.reactions = [toggleReaction(destination)];
    } catch (e) {
      out.problems.push(label + ' ' + layer.name + ' reaction rejected: ' + e.message);
      continue;
    }
    out.component.push(label + ' ' + layer.name + ' ON_CLICK -> CHANGE_TO ' + (destination === CHECKED ? 'Checked' : 'Unchecked'));
  }
  const a = ((variant.reactions || [])[0] || {}).actions || [];
  out.verified.push(label + ' frame reaction: ' + (a[0] ? a[0].navigation + ' ' + (a[0].destinationId === CHECKED ? 'Checked' : 'Unchecked') : 'none'));
}

const setB = set.absoluteBoundingBox;

// MARK: 3. the screen uses the instance, at 44 pt, in the checked state it was drawn in

const signup = await figma.getNodeByIdAsync(SIGNUP);
if (!signup) return { error: 'sign-up screen missing' };
const fb = signup.absoluteBoundingBox;

let oldRect = null;
try { oldRect = await figma.getNodeByIdAsync(OLD_RECT); } catch (e) { oldRect = null; }
let oldTick = null;
try { oldTick = await figma.getNodeByIdAsync(OLD_TICK); } catch (e) { oldTick = null; }
const oldBoxAbs = oldRect ? oldRect.absoluteBoundingBox : null;
const oldIndex = oldRect && oldRect.parent === signup ? signup.children.indexOf(oldRect) : signup.children.length;

let inst = signup.findOne(n => n.type === 'INSTANCE' && n.name === INSTANCE_NAME);
if (!inst) {
  if (!APPLY) {
    out.screen.push(INSTANCE_NAME + ' WOULD be created 44x44 at 13,545');
  } else {
    inst = checked.createInstance();
    inst.name = INSTANCE_NAME;
    signup.appendChild(inst);
    signup.insertChild(Math.min(oldIndex, signup.children.length - 1), inst);
    out.screen.push(INSTANCE_NAME + ' created from State=Checked');
  }
} else {
  out.alreadyDone.push(INSTANCE_NAME + ' already on the screen');
}

if (inst && APPLY) {
  // the instance follows the component's size until it is given one of its own; an explicit resize pins it
  if (Math.round(inst.width) !== HIT || Math.round(inst.height) !== HIT) inst.resize(HIT, HIT);
  inst.x = 13;
  inst.y = 545;
  const r = toggleReaction(UNCHECKED);
  const current = ((inst.reactions || [])[0] || {}).actions || [];
  if (!(current[0] && current[0].navigation === 'CHANGE_TO' && current[0].destinationId === UNCHECKED)) {
    try { inst.reactions = [r]; out.screen.push(INSTANCE_NAME + ' ON_CLICK -> CHANGE_TO Unchecked'); }
    catch (e) { out.problems.push('instance reaction rejected: ' + e.message); }
  } else {
    out.alreadyDone.push('instance already toggles');
  }
}

if (APPLY) {
  for (const [label, n] of [['rectangle', oldRect], ['"✓" text', oldTick]]) {
    if (!n) continue;
    const name = n.name;
    n.remove();
    out.screen.push('removed the old ' + label + ' "' + name + '"');
  }
}

// MARK: 4. the two earlier instances inherit the component's new size - keep their boxes where they were

const LEGACY = [
  { label: 'DARK_141 sign-out', id: '2145:463', boxAt: [310, 398] },
  { label: 'Sheet/Dialog component', id: '2145:466', boxAt: [282, 78] }
];
for (const l of LEGACY) {
  let n = null;
  try { n = await figma.getNodeByIdAsync(l.id); } catch (e) { n = null; }
  if (!n) { out.problems.push(l.label + ': instance ' + l.id + ' missing'); continue; }
  if (APPLY) {
    // same reason as the consent instance: pin the size instead of letting it follow the component
    if (Math.round(n.width) !== HIT || Math.round(n.height) !== HIT) n.resize(HIT, HIT);
    n.x = l.boxAt[0] - Math.round((HIT - BOX) / 2);
    n.y = l.boxAt[1] - Math.round((HIT - BOX) / 2);
  }
  const box = n.findOne(x => x.name === 'Box');
  const nb = n.absoluteBoundingBox, bb2 = box && box.absoluteBoundingBox;
  const parentB = n.parent.absoluteBoundingBox;
  const boxRel = bb2 ? [Math.round(bb2.x - parentB.x), Math.round(bb2.y - parentB.y)] : null;
  out.verified.push(l.label + ': instance ' + Math.round(n.width) + 'x' + Math.round(n.height) +
    ' at ' + Math.round(n.x) + ',' + Math.round(n.y) + ', box at ' + (boxRel ? boxRel.join(',') : '?'));
  if (Math.round(n.width) !== HIT) out.problems.push(l.label + ': instance is ' + Math.round(n.width) + ' wide, expected 44');
  if (boxRel && (Math.abs(boxRel[0] - l.boxAt[0]) > 1 || Math.abs(boxRel[1] - l.boxAt[1]) > 1)) {
    out.problems.push(l.label + ': box is at ' + boxRel.join(',') + ', expected ' + l.boxAt.join(','));
  }
}

// MARK: 5. verification, read back


if (inst) {
  const box = inst.findOne(n => n.name === 'Box');
  const check = inst.findOne(n => n.name === 'Check');
  const ib = inst.absoluteBoundingBox;
  const bb = box && box.absoluteBoundingBox;
  const cb = check && check.absoluteBoundingBox;
  const hex = c => '#' + [c.r, c.g, c.b].map(v => Math.round(v * 255).toString(16).padStart(2, '0')).join('');
  out.verified.push('instance ' + Math.round(inst.width) + 'x' + Math.round(inst.height) + ' at ' +
    Math.round(inst.x) + ',' + Math.round(inst.y) + ' (frame-relative)');
  out.verified.push('box ' + Math.round(bb.width) + 'x' + Math.round(bb.height) + ' at ' +
    Math.round(bb.x - ib.x) + ',' + Math.round(bb.y - ib.y) + ' inside the instance; absolute ' +
    Math.round(bb.x - fb.x) + ',' + Math.round(bb.y - fb.y));
  out.verified.push('check ' + Math.round(cb.width) + 'x' + Math.round(cb.height) + ' at ' +
    Math.round(cb.x - bb.x) + ',' + Math.round(cb.y - bb.y) + ' inside the box, stroke ' +
    (check.strokes[0] && check.strokes[0].color ? hex(check.strokes[0].color) : 'none'));
  if (oldBoxAbs) {
    const dx = Math.round(bb.x - oldBoxAbs.x), dy = Math.round(bb.y - oldBoxAbs.y);
    out.verified.push('box moved ' + dx + ',' + dy + ' from the old rectangle');
    if (Math.abs(dx) > 1 || Math.abs(dy) > 1) out.problems.push('the box is not where the old checkbox was (' + dx + ',' + dy + ')');
  }
  if (Math.round(inst.width) !== HIT || Math.round(inst.height) !== HIT) out.problems.push('instance is not 44x44');
  const relBox = [Math.round(bb.x - ib.x), Math.round(bb.y - ib.y)];
  if (relBox[0] !== 11 || relBox[1] !== 11) out.problems.push('box is not centred in the 44 pt instance: ' + relBox);
  if (!check) out.problems.push('the instance has no check layer');
}

const leftoverGlyph = signup.findAll(n => n.type === 'TEXT' && n.characters.trim() === '\u2713');
if (leftoverGlyph.length) out.problems.push(leftoverGlyph.length + ' "✓" glyph layer(s) still on the screen');

return out;

out.verified.push('set now ' + Math.round(setB.width) + 'x' + Math.round(setB.height) + ' at ' + Math.round(setB.x) + ',' + Math.round(setB.y));

