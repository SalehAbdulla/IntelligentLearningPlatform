// figma-plan-ticks.js - make Today's plan ticks real toggles, using the file's own pattern.
//
//   node tools/figma-cli.js script uzTHnydXGeZSmImS5k2cLv tools/figma-plan-ticks.js "plan tick toggles"
//
// WHY. The three status boxes on Home were painted, not wired: no reaction, no variable, so a tap did
// nothing. The file already solves this on the Accessibility switches (936:1210): a base layer always
// visible, an "on" overlay whose VISIBILITY is bound to a boolean variable, a hit area that is always
// present and sets the boolean true, and a second hit area whose visibility is bound to the same boolean
// and sets it false. This script copies that mechanism rather than inventing one.
//
// A checkbox needs both directions visible, so each row gets TWO booleans (done / pending) toggled in
// opposite directions by the same clicks: Figma can bind visibility to a variable but cannot bind "not a
// variable", and this is the cheapest way to get a two-state visual without a component variant.
//
// Defaults mirror the drawing: row 1 done, rows 2-3 pending ("1 of 3 done").
const APPLY = true;
const HOME = '85:236';
const COLLECTION = 'Prototype · Plan';
const ROWS = [
  { label: 'Data Structures - Trees', done: true },
  { label: 'Chemistry - Flashcards', done: false },
  { label: 'Maths - Quiz 2', done: false }
];
const hex = c => '#' + [c.r, c.g, c.b].map(v => Math.round(v * 255).toString(16).padStart(2, '0')).join('');
const rgb = h => ({ r: parseInt(h.slice(1, 3), 16) / 255, g: parseInt(h.slice(3, 5), 16) / 255, b: parseInt(h.slice(5, 7), 16) / 255 });
const out = { vars: [], rows: [], wired: [], skipped: [], problems: [] };

const page = await figma.getNodeByIdAsync('83:2');
await figma.setCurrentPageAsync(page);
const s = await figma.getNodeByIdAsync(HOME);
const ca = s.findOne(n => n.name === 'contentArea');
const sb = ca.absoluteBoundingBox;
const rel = n => ({ x: Math.round(n.absoluteBoundingBox.x - sb.x), y: Math.round(n.absoluteBoundingBox.y - sb.y), w: Math.round(n.width), h: Math.round(n.height) });

// one collection, two booleans per row
let coll = (await figma.variables.getLocalVariableCollectionsAsync()).find(c => c.name === COLLECTION);
if (!coll && APPLY) coll = figma.variables.createVariableCollection(COLLECTION);
const modeId = coll ? coll.modes[0].modeId : null;
const existing = await figma.variables.getLocalVariablesAsync('BOOLEAN');
const getVar = (name, initial) => {
  let v = existing.find(x => x.name === name);
  if (!v && APPLY) {
    v = figma.variables.createVariable(name, coll, 'BOOLEAN');
    v.setValueForMode(modeId, initial);
    out.vars.push(name + ' = ' + initial);
  }
  return v;
};

for (const row of ROWS) {
  const slug = row.label.toLowerCase().replace(/[^a-z0-9]+/g, '-').replace(/^-|-$/g, '');
  const vDone = getVar('plan/' + slug + '/done', row.done);
  const vPending = getVar('plan/' + slug + '/pending', !row.done);
  if (!vDone || !vPending) { out.problems.push(row.label + ': variables unavailable'); continue; }

  const label = ca.children.find(n => n.type === 'TEXT' && (n.characters || '').trim() === row.label);
  const icon = ca.children.find(n => n.name === 'Plan icon · ' + row.label);
  const box = ca.children.find(n => n.name === 'Plan status · ' + row.label);
  if (!label || !icon || !box) { out.problems.push(row.label + ': parts missing'); continue; }
  const y = rel(box).y;

  // the existing layers become the PENDING state and are bound to the pending boolean
  if (APPLY) {
    label.fills = [{ type: 'SOLID', color: rgb('#f1f5f9') }];
    try { label.textDecoration = 'NONE'; } catch (e) { /* older documents */ }
    label.setBoundVariable('visible', vPending);
    icon.opacity = 1;
    icon.setBoundVariable('visible', vPending);
    box.fills = [];
    box.strokes = [{ type: 'SOLID', color: rgb('#475569') }];
    box.strokeWeight = 1.5;
    box.setBoundVariable('visible', vPending);
  }

  // done label / icon / box + tick, all bound to the done boolean
  if (APPLY && !ca.children.find(n => n.name === 'Plan done label · ' + row.label)) {
    const dl = label.clone();
    dl.name = 'Plan done label · ' + row.label;
    ca.appendChild(dl);
    dl.x = label.x; dl.y = label.y;
    dl.fills = [{ type: 'SOLID', color: rgb('#94a3b8') }];
    try { dl.textDecoration = 'STRIKETHROUGH'; } catch (e) { out.problems.push('strike ' + row.label + ': ' + e.message); }
    dl.setBoundVariable('visible', vDone);

    const di = icon.clone();
    di.name = 'Plan done icon · ' + row.label;
    ca.appendChild(di);
    di.x = icon.x; di.y = icon.y;
    di.opacity = 0.5;
    di.setBoundVariable('visible', vDone);

    const db = box.clone();
    db.name = 'Plan done box · ' + row.label;
    ca.appendChild(db);
    db.x = box.x; db.y = box.y;
    db.fills = [{ type: 'SOLID', color: rgb('#0a84ff') }];
    db.strokes = [];
    db.setBoundVariable('visible', vDone);

    const tick = figma.createNodeFromSvg('<svg xmlns="http://www.w3.org/2000/svg" width="12" height="12" viewBox="0 0 12 12"><path d="M2 6.2 L4.8 9 L10 3.2" fill="none" stroke="#ffffff" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"/></svg>');
    tick.name = 'Plan done tick · ' + row.label;
    ca.appendChild(tick);
    tick.x = rel(box).x + 3; tick.y = rel(box).y + 3;
    tick.setBoundVariable('visible', vDone);
  }

  // two stacked 44x44 targets, exactly as the Accessibility rows do it
  const mk = (name, boundVar, value, otherVar, initial) => {
    let h = ca.children.find(n => n.name === name);
    if (!h && APPLY) {
      h = figma.createRectangle();
      h.name = name;
      h.resize(44, 44);
      h.fills = [{ type: 'SOLID', color: rgb('#0b1220'), opacity: 0.01 }];
      ca.appendChild(h);
      if (initial !== undefined) h.setBoundVariable('visible', initial);
    }
    if (!h) return null;
    if (APPLY) {
      h.x = rel(box).x - 13; h.y = rel(box).y - 13;
      if (!(h.reactions || []).length) {
        try {
          // variableValue must be a typed value object, not a bare boolean
          h.reactions = [{
            trigger: { type: 'ON_CLICK' },
            actions: [
              { type: 'SET_VARIABLE', variableId: boundVar.id, variableValue: { value: value, type: 'BOOLEAN', resolvedType: 'BOOLEAN' } },
              { type: 'SET_VARIABLE', variableId: otherVar.id, variableValue: { value: !value, type: 'BOOLEAN', resolvedType: 'BOOLEAN' } }
            ]
          }];
          out.wired.push(name + ' -> done=' + value + ' / pending=' + !value);
        } catch (e) { out.problems.push(name + ': ' + e.message.slice(0, 160)); }
      }
    }
    return h;
  };
  const on = mk('Hit area · ' + row.label + ' (off → on)', vDone, true, vPending);
  const off = mk('Hit area · ' + row.label + ' (on → off)', vDone, false, vPending, vDone);

  out.wired.push(row.label + ': targets at ' + Math.round(rel(box).x - 13) + ',' + (y - 13) +
    ' — "off → on" always present, "on → off" bound to the row\'s own done boolean');
}

return out;
