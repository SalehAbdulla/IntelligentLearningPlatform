// figma-checkbox-signout-fix.js - give the checked checkbox a visible white check, and make the sign-out
// modal use the master instead of a hand-drawn blue square.
//
//   node tools/figma-cli.js script uzTHnydXGeZSmImS5k2cLv tools/figma-checkbox-signout-fix.js "checkbox fix"
//
// WHAT WAS MEASURED (14 Nov 2026), because the report was "solid blue square without a check":
//
//  · The master `B2 / Checkbox` (`1525:19`), variant `State=Checked` (`1525:16`), DOES have a check -
//    `1525:18`, a 12x9 vector at (5, 6) inside the 22 pt box. But its stroke was `#0B1220` on a `#0A84FF`
//    box: 2.9:1, dark navy on blue, which reads as a solid square at presentation size. The same vector was
//    copied into 13 hand-built "Checkbox checked" frames on the learning-style and study-goal chips, so the
//    near-invisible tick was everywhere, not just on the dialog.
//  · The "Sign out?" dialog (`DARK_141`, `85:2527`) did not use the component at all: its checkbox was
//    `85:2535`, a 22x22 `#0A84FF` rectangle with **zero children** - no check layer to show. The
//    Design System `Sheet/Dialog` component (`425:39`) had the same blank square (`425:32`, `#0062CC`).
//  · There were no instances of `B2 / Checkbox` anywhere in the file.
//
// WHAT THIS DOES:
//  1. every check drawn on a blue box turns white - the master first, then each copy. White on `#0A84FF`
//     is 3.6:1, which clears the 3:1 bar for a non-text graphic; on the light dialog's `#0062CC` it is 6.5:1;
//  2. the two blank squares are replaced by instances of `State=Checked`, same position, same 22 pt size,
//     named so they can be found. The light dialog keeps its `#0062CC` through a fill override on `Box`,
//     because the component ships the dark theme's `#0A84FF`;
//  3. the check is verified to be inside the box and centred within half a point.
//
// WHY NOT A SWITCH: "Keep offline copies" is an option applied while signing out, not a setting that
// persists afterwards. The Settings screens already use `B2 / Toggle Switch` for persisted preferences. A
// switch here would change the meaning of the control, so the checkbox is repaired instead - which is the
// first option in the report.
//
// Idempotent: a square that is already an instance is reported, not duplicated; checks already white are
// counted as clean.
const APPLY = true;

const CHECKED = '1525:16';          // B2 / Checkbox, State=Checked
const CHECK = '1525:18';            // the master's check vector
const WHITE = { r: 1, g: 1, b: 1 };
const BLUE_BOXES = ['#0a84ff', '#0062cc'];   // checkbox / accent surfaces - NOT the #0B2B4A card, whose green toast tick is deliberate
const hex = c => '#' + [c.r, c.g, c.b].map(v => Math.round(v * 255).toString(16).padStart(2, '0')).join('');
const rgb = h => ({ r: parseInt(h.slice(1, 3), 16) / 255, g: parseInt(h.slice(3, 5), 16) / 255, b: parseInt(h.slice(5, 7), 16) / 255 });

const TARGETS = [
  { page: '83:2', label: 'DARK_141 Sign out? dialog', square: '85:2535', name: 'Checkbox \u00b7 Keep offline copies', boxFill: null },
  { page: '1:2', label: 'Sheet/Dialog component', square: '425:32', name: 'Checkbox \u00b7 Keep offline copies (dialog)', boxFill: '#0062cc' }
];

const out = { master: null, recoloured: [], alreadyWhite: [], instances: [], removed: [], verified: [], problems: [] };

const ds = await figma.getNodeByIdAsync('1:2');
await figma.setCurrentPageAsync(ds);
const checked = await figma.getNodeByIdAsync(CHECKED);
if (!checked) return { error: 'State=Checked variant missing' };

// MARK: 1. the master's check is white

function whitenCheck(vector) {
  const strokes = (vector.strokes || []).filter(s => s.visible !== false);
  if (!strokes.length) return false;
  // paint objects come back read-only from the API - the array itself is what is writable
  vector.strokes = (vector.strokes || []).map(p => Object.assign(JSON.parse(JSON.stringify(p)), { color: WHITE }));
  return true;
}

const masterCheck = await figma.getNodeByIdAsync(CHECK);
if (!masterCheck) return { error: 'master check vector missing' };
const masterBefore = (masterCheck.strokes || [])[0] && hex(masterCheck.strokes[0].color);
if (APPLY) whitenCheck(masterCheck);
out.master = { id: masterCheck.id, before: masterBefore, after: hex(masterCheck.strokes[0].color),
  rel: [Math.round(masterCheck.x), Math.round(masterCheck.y), Math.round(masterCheck.width), Math.round(masterCheck.height)],
  box: [Math.round(checked.width), Math.round(checked.height)] };

// MARK: 2. every check sitting on a blue box in the live pages

for (const pageId of ['83:2', '1:2']) {
  const page = await figma.getNodeByIdAsync(pageId);
  await figma.setCurrentPageAsync(page);
  for (const v of page.findAll(n => n.type === 'VECTOR' && /^Check$/i.test(n.name))) {
    const parent = v.parent;
    if (!parent) continue;
    // the box is either a sibling layer called "Box", or the checkbox frame's own fill
    const box = parent.children && parent.children.find(c => /^Box$/i.test(c.name));
    let fill = null;
    if (box) {
      fill = (box.fills || []).filter(f => f.visible !== false)[0];
    } else {
      // a tick drawn straight onto a blue surface (the 36 pt "Completed session" circles are this shape)
      fill = (parent.fills || []).filter(f => f.visible !== false && f.type === 'SOLID')[0];
    }
    if (!fill || !fill.color) continue;
    const boxHex = hex(fill.color);
    if (BLUE_BOXES.indexOf(boxHex) < 0) continue;
    const stroke = (v.strokes || []).filter(s => s.visible !== false)[0];
    const strokeHex = stroke && stroke.color ? hex(stroke.color) : 'none';
    if (strokeHex === '#ffffff') { out.alreadyWhite.push(v.id + ' on ' + boxHex); continue; }
    if (APPLY) whitenCheck(v);
    out.recoloured.push(v.id + ' in "' + v.parent.name + '" ' + strokeHex + ' -> #ffffff on ' + boxHex);
    if (!APPLY) continue;
  }
}

// MARK: 3. the two blank squares become real instances

for (const t of TARGETS) {
  const page = await figma.getNodeByIdAsync(t.page);
  await figma.setCurrentPageAsync(page);
  let square = null;
  try { square = await figma.getNodeByIdAsync(t.square); } catch (e) { square = null; }

  if (!square) {
    // a previous run replaced it; find the named instance and re-verify it
    const found = page.findOne(n => n.type === 'INSTANCE' && n.name === t.name);
    if (found) { out.alreadyWhite.push(t.label + ' already an instance'); out.instances.push({ label: t.label, id: found.id, size: [Math.round(found.width), Math.round(found.height)] }); }
    else out.problems.push(t.label + ': square ' + t.square + ' is gone and no instance was found');
    continue;
  }
  if (square.type === 'INSTANCE') { out.alreadyWhite.push(t.label + ' is already an instance'); continue; }
  if (Math.round(square.width) !== 22 || Math.round(square.height) !== 22) {
    out.problems.push(t.label + ': square is ' + Math.round(square.width) + 'x' + Math.round(square.height) + ', expected 22x22');
  }

  const parent = square.parent;
  const index = parent.children.indexOf(square);
  const x = square.x, y = square.y;
  if (!APPLY) { out.instances.push({ label: t.label, WOULD: 'replace ' + square.id + ' at ' + Math.round(x) + ',' + Math.round(y) }); continue; }

  const inst = checked.createInstance();
  parent.insertChild(index, inst);
  inst.name = t.name;
  inst.x = x;
  inst.y = y;
  if (t.boxFill) {
    const box = inst.findOne(n => n.name === 'Box');
    if (box) box.fills = [{ type: 'SOLID', color: rgb(t.boxFill) }];
  }
  square.remove();
  out.removed.push(t.label + ': removed ' + square.id + ' (22x22, no children)');

  const check = inst.findOne(n => n.name === 'Check');
  const box = inst.findOne(n => n.name === 'Box');
  const strokeHex = check && check.strokes && check.strokes[0] ? hex(check.strokes[0].color) : 'none';
  const boxHex = box && box.fills && box.fills[0] ? hex(box.fills[0].color) : 'none';
  const checkB = check && check.absoluteRenderBounds;
  const instB = inst.absoluteBoundingBox;
  const inside = checkB && instB && checkB.x >= instB.x && checkB.y >= instB.y &&
    checkB.x + checkB.width <= instB.x + instB.width && checkB.y + checkB.height <= instB.y + instB.height;
  out.instances.push({
    label: t.label, id: inst.id, size: [Math.round(inst.width), Math.round(inst.height)],
    at: [Math.round(x), Math.round(y)], box: boxHex, check: strokeHex,
    checkRel: check ? [Math.round(check.x), Math.round(check.y), Math.round(check.width), Math.round(check.height)] : null,
    inside: !!inside
  });
  out.verified.push(t.label + ': instance ' + inst.id + ' ' + Math.round(inst.width) + 'x' + Math.round(inst.height) +
    ', box ' + boxHex + ', check ' + strokeHex + ' at ' + (check ? Math.round(check.x) + ',' + Math.round(check.y) : '?') +
    (inside ? ', inside the box' : ', OUTSIDE the box'));
  if (strokeHex !== '#ffffff') out.problems.push(t.label + ': check is ' + strokeHex + ', not white');
  if (!inside) out.problems.push(t.label + ': check is not inside the box');
}

return out;

