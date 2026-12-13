// figma-flow-audit.js - end-to-end prototype QA over the seven screens that carry the flows.
//
// WHAT IT PROVES
//   · the onboarding chain is unbroken: Your studies -> How do you study -> Your study goals
//     -> You're all set -> Home, each through its Primary CTA;
//   · every course chip, study-method card and goal chip has BOTH state layers wired to the
//     same boolean, set true from the unselected layer and false from the selected one, so the
//     swap works in both directions;
//   · the year pills move between the four state frames and Year 1 returns from 2/3/4;
//   · the weekly preset pills and slider reach the 8 h / 20 h state frames;
//   · Home's four quick actions are wired on card, label and icon, and the bell and Continue
//     card go to the notification inbox and the review front;
//   · the Profile rows and the editor's Cancel/Save land where docs/20 §9.8–9.9 says;
//   · no NAVIGATE action on these screens points at a missing node.
//
//   node tools/figma-cli.js script uzTHnydXGeZSmImS5k2cLv tools/figma-flow-audit.js "flow audit"
const out = [];
let failures = 0;
const fail = m => { failures++; out.push('FAIL  ' + m); };
const pass = m => out.push('PASS  ' + m);

const page = await figma.getNodeByIdAsync('83:2');
await page.loadAsync();
await figma.setCurrentPageAsync(page);

const node = async id => { try { return await figma.getNodeByIdAsync(id); } catch (e) { return null; } };
const nameOf = async id => { const n = await node(id); return n ? n.name : 'MISSING:' + id; };
// Figma layer names still use em/en dashes in places, so compare names with dashes normalised.
const norm = s => (s || '').replace(/[\u2014\u2013]/g, '-');

const ONBOARD = ['85:123', '85:157', '85:185', '85:214'];
for (const id of ONBOARD.concat(['85:236', '85:285', '85:339'])) {
  if (!(await node(id))) fail('screen ' + id + ' not found');
}

// 1. unbroken chain of Primary CTAs
const CHAIN = [['85:123', 'DARK_12'], ['85:157', 'DARK_13'], ['85:185', 'DARK_14'], ['85:214', 'DARK_15']];
for (const [id, expectName] of CHAIN) {
  const s = await node(id);
  if (!s) continue;
  const cta = s.findAll(n => n.name === 'Primary CTA')[0];
  const a = cta && cta.reactions[0] && cta.reactions[0].actions[0];
  const dest = a && a.destinationId ? await nameOf(a.destinationId) : 'none';
  if (dest.indexOf(expectName) === 0) pass('CTA ' + s.name + ' -> ' + dest);
  else fail('CTA ' + s.name + ' -> ' + dest + ', expected ' + expectName);
}

// 2. state layers: unselected sets true, selected sets false, both on one boolean
async function checkToggle(scope, label, pattern) {
  const s = await node(scope);
  if (!s) return;
  const un = s.findAll(n => pattern('unselected').test(n.name || '') && (n.reactions || []).length)[0];
  const sel = s.findAll(n => pattern('selected').test(n.name || '') && (n.reactions || []).length)[0];
  if (!un || !sel) { fail(label + ' (' + scope + '): ' + (!un ? 'no wired unselected layer' : 'no wired selected layer')); return; }
  const au = un.reactions[0].actions[0];
  const as = sel.reactions[0].actions[0];
  const okVar = au.variableId && au.variableId === as.variableId;
  const okVals = au.variableValue && as.variableValue && au.variableValue.value === true && as.variableValue.value === false;
  if (okVar && okVals) pass(label + ': both states toggle one boolean');
  else fail(label + ': variable/value mismatch');
}

// 3. course chips (five), study methods (four), goals (three)
const COURSES = ['CS201', 'CS202', 'MATH201', 'BIS301', 'BUS204'];
for (const code of COURSES) {
  await checkToggle('85:123', code + ' chip', state => new RegExp('^' + code + ' chip ' + state + '$'));
}
const METHODS = [['Visual', 'Visual card'], ['Verbal', 'Verbal card'], ['Reading', 'Reading card'], ['Hands-on', 'Hands-on card']];
for (const [key, label] of METHODS) {
  await checkToggle('85:157', label, state => new RegExp('^' + key + ' card ' + state + '$'));
}
const GOALS = ['Ace final exams', 'Daily consistent revision', 'Catch up on backlog'];
for (const g of GOALS) {
  await checkToggle('85:185', g, state => new RegExp('^' + g.replace(/[.*+?^${}()|[\]\\]/g, '\\$&') + ' chip ' + state + '$'));
}

// 4. year pills: 2/3/4 reach their state frames, Year 1 comes back from each
const studies = await node('85:123');
for (const [label, expect] of [['Year 2 hit', 'DARK_11c'], ['Year 3 hit', 'DARK_11d'], ['Year 4 hit', 'DARK_11e']]) {
  const hit = studies.children.filter(n => n.name === label)[0];
  const a = hit && hit.reactions[0] && hit.reactions[0].actions[0];
  const dest = a && a.destinationId ? await nameOf(a.destinationId) : 'none';
  if (dest.indexOf(expect) === 0) pass(label + ' -> ' + dest);
  else fail(label + ' -> ' + dest + ', expected ' + expect);
}
for (const framePrefix of ['DARK_11c', 'DARK_11d', 'DARK_11e']) {
  const f = page.findAll(n => n.type === 'FRAME' && n.name.indexOf(framePrefix) === 0)[0];
  if (!f) { fail(framePrefix + ' missing'); continue; }
  const hit = f.children.filter(n => n.name === 'Year 1 hit')[0];
  const a = hit && hit.reactions[0] && hit.reactions[0].actions[0];
  const dest = a && a.destinationId ? await nameOf(a.destinationId) : 'none';
  if (dest.indexOf('DARK_11_') === 0) pass(f.name + ' Year 1 -> ' + dest);
  else fail(f.name + ' Year 1 -> ' + dest);
}

// 5. weekly presets + slider
const goalScreen = await node('85:185');
for (const [label, expect] of [['Preset 8h', 'DARK_13b'], ['Preset 20h', 'DARK_13c'], ['Slider thumb', 'DARK_13c']]) {
  const n = goalScreen.findAll(x => x.name === label && (x.reactions || []).length)[0];
  const a = n && n.reactions[0].actions[0];
  const dest = a && a.destinationId ? await nameOf(a.destinationId) : 'none';
  if (dest.indexOf(expect) === 0) pass(label + ' -> ' + dest);
  else fail(label + ' -> ' + dest + ', expected ' + expect);
}

// 6. Home quick actions, bell, Continue card
const home = await node('85:236');
for (const [label, expect] of [
  ['Upload', 'DARK_26'], ['Summarise', 'DARK_35'], ['Quiz', 'DARK_52'], ['Plan', 'DARK_65'],
  ['Icon - Summarise', 'DARK_35'], ['Hit area · Bell', 'DARK_128'], ['Continue card', 'DARK_46']
]) {
  const n = home.findAll(x => norm(x.name) === norm(label) && (x.reactions || []).length)[0];
  const a = n && n.reactions[0].actions[0];
  const dest = a && a.destinationId ? await nameOf(a.destinationId) : 'none';
  if (dest.indexOf(expect) === 0) pass('Home ' + label + ' -> ' + dest);
  else fail('Home ' + label + ' -> ' + dest + ', expected ' + expect);
}

// 7. Profile rows and the editor's two exits
const ROWS = {
  'Profile details': 'DARK_17',
  'Notifications': 'DARK_19',
  'Accessibility': 'DARK_20',
  'Language': 'DARK_21',
  'Subscription': 'DARK_174'
};
const profile = await node('85:285');
for (const label of Object.keys(ROWS)) {
  const hit = profile.children.filter(n => n.name === 'Hit area · ' + label)[0];
  const a = hit && hit.reactions[0] && hit.reactions[0].actions[0];
  const dest = a && a.destinationId ? await nameOf(a.destinationId) : 'none';
  if (dest.indexOf(ROWS[label]) === 0) pass('Profile row ' + label + ' -> ' + dest);
  else fail('Profile row ' + label + ' -> ' + dest + ', expected ' + ROWS[label]);
}
const edit = await node('85:339');
for (const label of ['Cancel', 'Save']) {
  const t = edit.children.filter(n => n.type === 'TEXT' && n.characters === label)[0];
  const a = t && t.reactions[0] && t.reactions[0].actions[0];
  const dest = a && a.destinationId ? await nameOf(a.destinationId) : 'none';
  if (dest.indexOf('DARK_16') === 0) pass('Edit ' + label + ' -> ' + dest);
  else fail('Edit ' + label + ' -> ' + dest);
}

// 8. no dangling destinations anywhere in the audited screens
let dangling = 0;
let links = 0;
for (const id of ['85:123', '85:157', '85:185', '85:214', '85:236', '85:285', '85:339']) {
  const s = await node(id);
  if (!s) continue;
  for (const n of s.findAll(x => (x.reactions || []).length > 0)) {
    for (const r of n.reactions) for (const a of r.actions || []) {
      if (a.type !== 'NODE') continue;
      links++;
      if (!(await node(a.destinationId))) { dangling++; out.push('FAIL  dangling -> ' + a.destinationId + ' from ' + n.name); }
    }
  }
}
if (dangling) failures += dangling;
else pass('all ' + links + ' NAVIGATE destinations resolve');

// 9. every audited screen can be left, and the settings backs are history-aware
for (const [id, expect] of [['85:157', 'DARK_11'], ['85:185', 'DARK_12']]) {
  const s = await node(id);
  const hit = s.findAll(n => n.name === 'Back hit area' && (n.reactions || []).length)[0];
  const a = hit && hit.reactions[0].actions[0];
  const dest = a && a.destinationId ? await nameOf(a.destinationId) : 'none';
  if (dest.indexOf(expect) === 0) pass('Back ' + s.name + ' -> ' + dest);
  else fail('Back ' + s.name + ' -> ' + dest);
}
for (const [id, mode, expect] of [
  ['936:1158', 'BACK', ''],
  ['936:1210', 'BACK', ''],
  ['936:1258', 'BACK', ''],
  ['359:246', 'BACK', '']
]) {
  const s = await node(id);
  if (!s) { fail(id + ' missing'); continue; }
  const hit = s.findAll(n => (n.reactions || []).some(r => (r.actions || []).some(a =>
    mode === 'BACK' ? a.type === 'BACK' : (a.type === 'NODE' && a.destinationId))));
  if (!hit.length) { fail(s.name + ': no ' + mode + ' exit'); continue; }
  if (mode === 'BACK') pass(s.name + ': ' + hit.length + ' history-aware Back node(s)');
  else {
    const a = hit[0].reactions[0].actions[0];
    const dest = await nameOf(a.destinationId);
    if (dest.indexOf(expect) === 0) pass(s.name + ': Back -> ' + dest);
    else fail(s.name + ': Back -> ' + dest + ', expected ' + expect);
  }
}

// 10. subscription chain: manage -> confirm -> cancelled, with a way out at every step
const SUB = [
  ['359:289', 'DARK_177', 'DARK_174 cancel action'],
  ['359:436', 'DARK_178', 'DARK_177 confirm action'],
  ['359:486', 'DARK_118', 'DARK_178 back-to-plans action']
];
for (const [id, expect, label] of SUB) {
  const n = await node(id);
  const a = n && n.reactions[0] && n.reactions[0].actions[0];
  const dest = a && a.destinationId ? await nameOf(a.destinationId) : 'none';
  if (dest.indexOf(expect) === 0) pass(label + ' -> ' + dest);
  else fail(label + ' -> ' + dest + ', expected ' + expect);
}
for (const id of ['359:246', '359:393', '359:451']) {
  const s = await node(id);
  const back = s.findAll(n => (n.reactions || []).some(r => (r.actions || []).some(a => a.type === 'BACK')));
  if (back.length) pass(s.name + ': has a Return-to-app Back');
  else fail(s.name + ': no return action');
}

// 11. Notifications screen: seven two-way switches on the B2 / Toggle Switch component,
//     the inbox row, the explicit back
const compSet = (await figma.getNodeByIdAsync('1:2')).findAll(n =>
  n.type === 'COMPONENT_SET' && n.name === 'B2 / Toggle Switch')[0];
if (!compSet) fail('B2 / Toggle Switch component set missing');
else {
  const off = compSet.children.filter(c => c.name === 'State=Off')[0];
  const on = compSet.children.filter(c => c.name === 'State=On')[0];
  const trackFill = c => {
    const t = c && c.children.filter(n => n.name === 'Track')[0];
    if (!t || !t.fills[0] || t.fills[0].type !== 'SOLID') return 'none';
    const col = t.fills[0].color;
    return '#' + [col.r, col.g, col.b].map(v => Math.round(v * 255).toString(16).padStart(2, '0')).join('').toUpperCase();
  };
  const thumbX = c => {
    const th = c && c.children.filter(n => n.name === 'Thumb')[0];
    return th ? Math.round(th.absoluteBoundingBox.x - c.absoluteBoundingBox.x) : -1;
  };
  if (off && on && trackFill(off) === '#1E293B' && thumbX(off) === 2 &&
      trackFill(on) === '#0A84FF' && thumbX(on) === 22) {
    pass('B2 / Toggle Switch: Off #1E293B thumb left, On #0A84FF thumb right');
  } else {
    fail('B2 / Toggle Switch variants are wrong: Off ' + trackFill(off) + '@' + thumbX(off) + ', On ' + trackFill(on) + '@' + thumbX(on));
  }
}
const notif = await node('936:1158');
const SWITCHES = ['Study session reminders', 'Quiz due dates', 'Streak nudge', 'Tutor announcements',
  'Group activity', 'Moderation outcomes', 'Product news'];
for (const label of SWITCHES) {
  const base = notif.children.filter(n => n.name === 'Toggle · ' + label)[0];
  const on = notif.children.filter(n => n.name === 'Toggle on · ' + label)[0];
  const offHit = notif.children.filter(n => n.name === 'Hit area · ' + label + ' (off → on)')[0];
  const onHit = notif.children.filter(n => n.name === 'Hit area · ' + label + ' (on → off)')[0];
  const a1 = offHit && offHit.reactions[0] && offHit.reactions[0].actions[0];
  const a2 = onHit && onHit.reactions[0] && onHit.reactions[0].actions[0];
  const problems = [];
  if (!base || !on) problems.push('missing instance');
  else {
    if (base.mainComponent.name !== 'State=Off') problems.push('base is ' + base.mainComponent.name);
    if (on.mainComponent.name !== 'State=On') problems.push('overlay is ' + on.mainComponent.name);
    const visual = n => (n.overrides || []).filter(o => (o.overriddenFields || []).some(f => f !== 'name' && f !== 'boundVariables'));
    if (visual(base).length || visual(on).length) problems.push('visual overrides present');
    if (!(on.boundVariables && on.boundVariables.visible)) problems.push('On instance not visibility-bound');
    else if (a1 && on.boundVariables.visible.id !== a1.variableId) problems.push('On bound to another variable');
  }
  if (!offHit || !onHit) problems.push('missing hit area');
  if (!a1 || a1.type !== 'SET_VARIABLE' || a1.variableValue.value !== true) problems.push('off hit not setting true');
  if (!a2 || a2.type !== 'SET_VARIABLE' || a2.variableValue.value !== false) problems.push('on hit not setting false');
  if (a1 && a2 && a1.variableId !== a2.variableId) problems.push('two different variables');
  if (offHit && Math.round(offHit.absoluteBoundingBox.width) !== 334) problems.push('hit is not the full row');
  if (offHit && onHit && notif.children.indexOf(onHit) < notif.children.indexOf(offHit)) problems.push('on-hit is under off-hit');
  if (problems.length) fail('switch ' + label + ': ' + problems.join('; '));
  else pass('switch ' + label + ': Toggle Switch instances, two-way, 334 pt row');
}
for (const [id, label, expect] of [
  ['936:1206', 'inbox row', 'DARK_128'],
  ['936:1207', 'inbox label', 'DARK_128'],
  ['936:1208', 'inbox chevron', 'DARK_128']
]) {
  const n = await node(id);
  const a = n && n.reactions[0] && n.reactions[0].actions[0];
  const dest = a && a.destinationId ? await nameOf(a.destinationId) : 'none';
  if (dest.indexOf(expect) === 0) pass(label + ' -> ' + dest);
  else fail(label + ' -> ' + dest + ', expected ' + expect);
}

// 12. the inbox is entered from three different screens, so its back must be history-aware
for (const id of ['922:177', '922:178']) {
  const n = await node(id);
  const a = n && n.reactions[0] && n.reactions[0].actions[0];
  if (a && a.type === 'BACK') pass('inbox back ' + n.name + ' -> BACK');
  else fail('inbox back ' + id + ' -> ' + (a ? a.type + (a.destinationId ? ':' + a.destinationId : '') : 'none'));
}

// 12b. every settings back arrow is history-aware, not a hard jump
for (const [id, label] of [
  ['988:242', 'Notifications back hit'],
  ['936:1172', 'Notifications back arrow'],
  ['988:244', 'Accessibility back hit'],
  ['936:1224', 'Accessibility back arrow']
]) {
  const n = await node(id);
  const a = n && n.reactions[0] && n.reactions[0].actions[0];
  if (a && a.type === 'BACK') pass(label + ' -> BACK');
  else fail(label + ' -> ' + (a ? a.type + (a.destinationId ? ':' + a.destinationId : '') : 'none'));
}

// 14. Home scroll container keeps at least 90 pt of bottom padding for the floating nav
const contentArea = await node('1786:2');
if (!contentArea) fail('contentArea (1786:2) missing');
else {
  const spacer = contentArea.children.filter(c => /clearance/i.test(c.name || ''))[0];
  const h = spacer ? Math.round(spacer.absoluteBoundingBox.height) : 0;
  if (contentArea.overflowDirection === 'VERTICAL' && Math.round(contentArea.height) === 742 && h >= 90) {
    pass('Home scroll: 742 pt viewport with a ' + h + ' pt bottom spacer');
  } else {
    fail('Home scroll clearance: ' + h + ' pt spacer, overflow=' + contentArea.overflowDirection);
  }
}

// 13. Accessibility screen: the same component, no orphan chevron, explicit back
const a11y = await node('936:1210');
const A11Y = ['Larger text', 'Reduce motion', 'Dyslexia-friendly spacing', 'High contrast', 'Haptics'];
for (const label of A11Y) {
  const base = a11y.children.filter(n => n.name === 'Toggle · ' + label)[0];
  const on = a11y.children.filter(n => n.name === 'Toggle on · ' + label)[0];
  const offHit = a11y.children.filter(n => n.name === 'Hit area · ' + label + ' (off → on)')[0];
  const onHit = a11y.children.filter(n => n.name === 'Hit area · ' + label + ' (on → off)')[0];
  const a1 = offHit && offHit.reactions[0] && offHit.reactions[0].actions[0];
  const a2 = onHit && onHit.reactions[0] && onHit.reactions[0].actions[0];
  const problems = [];
  if (!base || !on) problems.push('missing instance');
  else {
    if (base.mainComponent.name !== 'State=Off') problems.push('base is ' + base.mainComponent.name);
    if (on.mainComponent.name !== 'State=On') problems.push('overlay is ' + on.mainComponent.name);
    if (!(on.boundVariables && on.boundVariables.visible)) problems.push('On instance not bound');
    const visual = n => (n.overrides || []).filter(o => (o.overriddenFields || []).some(f => f !== 'name' && f !== 'boundVariables'));
    if (visual(base).length || visual(on).length) problems.push('visual overrides present');
  }
  if (!a1 || a1.type !== 'SET_VARIABLE' || a1.variableValue.value !== true) problems.push('off hit not setting true');
  if (!a2 || a2.type !== 'SET_VARIABLE' || a2.variableValue.value !== false) problems.push('on hit not setting false');
  if (a1 && a2 && a1.variableId !== a2.variableId) problems.push('two different variables');
  if (problems.length) fail('a11y switch ' + label + ': ' + problems.join('; '));
  else pass('a11y switch ' + label + ': Toggle Switch instances, two-way');
}
const a11ySb = a11y.absoluteBoundingBox;
const orphan = a11y.children.filter(n => n.name === 'Chevron' &&
  Math.abs((n.absoluteBoundingBox.y - a11ySb.y) - 575) < 2)[0];
if (orphan) fail('Accessibility: orphan chevron still at y 575');
else pass('Accessibility: orphan chevron removed');
for (const [id, expect, label] of [
  ['936:1249', 'DARK_138', 'large-text row'],
  ['936:1251', 'DARK_138', 'large-text chevron']
]) {
  const n = await node(id);
  const a = n && n.reactions[0] && n.reactions[0].actions[0];
  const dest = a && a.destinationId ? await nameOf(a.destinationId) : 'none';
  if (dest.indexOf(expect) === 0) pass(label + ' -> ' + dest);
  else fail(label + ' -> ' + dest + ', expected ' + expect);
}

// the preview's back must pop history: a strict link to Accessibility cycles against
// Accessibility's own BACK (Preview -> Accessibility -> Progress -> Preview)
for (const id of ['928:76', '928:78']) {
  const n = await node(id);
  const a = n && n.reactions[0] && n.reactions[0].actions[0];
  if (a && a.type === 'BACK') pass('large-text preview back -> BACK');
  else fail('large-text preview back -> ' + (a ? a.type : 'none') + ', expected BACK');
}

// 15. Language & region: pickers, informational preview row, history-aware back
const lang = await node('936:1258');
for (const label of ['Region', 'Currency', 'Week starts on']) {
  const open = lang.children.filter(n => n.name === 'Hit area · ' + label + ' (open)')[0];
  const close = lang.children.filter(n => n.name === 'Hit area · ' + label + ' (close)')[0];
  const ao = open && open.reactions[0] && open.reactions[0].actions[0];
  const ac = close && close.reactions[0] && close.reactions[0].actions[0];
  const ok = open && close && ao && ao.type === 'SET_VARIABLE' && ao.variableValue.value === true &&
    ac && ac.type === 'SET_VARIABLE' && ac.variableValue.value === false &&
    ao.variableId === ac.variableId &&
    close.boundVariables && close.boundVariables.visible &&
    Math.round(open.absoluteBoundingBox.width) === 334;
  if (ok) pass('picker row ' + label + ': opens and closes on tap');
  else fail('picker row ' + label + ': incomplete');
}
if (!(await node('936:1281'))) pass('Language: redundant English pill removed');
else fail('Language: the redundant English pill is still present');
if (!(await node('936:1279'))) pass('Language: App language row has no dead chevron');
else fail('Language: App language still shows a disclosure chevron');
const noteNode = await node('936:1285');
const appRow = await node('936:1276');
const regionSection = await node('936:1286');
const gapRowNote = Math.round(noteNode.absoluteBoundingBox.y - (appRow.absoluteBoundingBox.y + appRow.height));
const gapNoteRegion = Math.round(regionSection.absoluteBoundingBox.y - (noteNode.absoluteBoundingBox.y + noteNode.height));
if (gapRowNote === 8 && gapNoteRegion === 20) {
  pass('Language: 8 pt under the row, 20 pt before REGION');
} else fail('Language gaps: row->note ' + gapRowNote + ', note->REGION ' + gapNoteRegion);
const langBackNode = await node('988:246');
const lb = langBackNode.absoluteBoundingBox;
const lbAction = langBackNode.reactions[0] && langBackNode.reactions[0].actions[0];
if (Math.round(lb.width) === 44 && Math.round(lb.height) === 44 && langBackNode.fills.length &&
    lbAction && lbAction.type === 'BACK') {
  pass('Language: 44 pt back target with BACK');
} else fail('Language: back target is not a painted 44x44 BACK');
for (const label of ['Region', 'Currency', 'Week starts on']) {
  const pnl = lang.children.filter(n => n.name === 'Picker · ' + label)[0];
  const opts = pnl ? pnl.children.filter(n => /^Option hit · /.test(n.name)) : [];
  const closes = opts.every(o => {
    const a = o.reactions[0] && o.reactions[0].actions[0];
    return a && a.variableValue.value === false;
  });
  if (pnl && pnl.boundVariables && pnl.boundVariables.visible &&
      Math.round(pnl.width) === 334 && opts.length === 3 && closes) {
    pass('menu ' + label + ': 334 pt dropdown, 3 closing options');
  } else fail('menu ' + label + ' incomplete');
}
if (!(await node('936:1305'))) pass('English layout row has no dead disclosure arrow');
else fail('English layout disclosure arrow still present');
for (const id of ['988:246', '936:1272']) {
  const n = await node(id);
  const a = n && n.reactions[0] && n.reactions[0].actions[0];
  if (a && a.type === 'BACK') pass('language back ' + n.name + ' -> BACK');
  else fail('language back ' + id);
}

// 16. Study Companion: suggestion chips, anchored composer, no menu-style rows
const coach = await node('85:2336');
const coachSb = coach.absoluteBoundingBox;
const coachChips = coach.children.filter(n => /^Chip · /.test(n.name || ''));
if (coachChips.length === 4) pass('Coach: 4 suggestion chips');
else fail('Coach: ' + coachChips.length + ' chips, expected 4');
for (const c of coachChips) {
  const label = c.children.filter(n => n.type === 'TEXT')[0];
  const a1 = c.reactions[0] && c.reactions[0].actions[0];
  const a2 = label && label.reactions[0] && label.reactions[0].actions[0];
  const cb = c.absoluteBoundingBox;
  const ok = a1 && a1.type === 'NODE' && a2 && a2.type === 'NODE' &&
    Math.round(c.height) === 36 && Math.round(c.cornerRadius) === 18 &&
    (cb.x - coachSb.x) >= 28 && (cb.x - coachSb.x + cb.width) <= 362;
  if (ok) pass('Coach chip ' + c.name.replace('Chip · ', '') + ': pill, both nodes wired');
  else fail('Coach chip ' + c.name + ': not a compliant pill chip');
}
if (!coach.findAll(n => /chevron-right/i.test(n.name || '')).length) pass('Coach: no disclosure arrows on prompts');
else fail('Coach: prompt chevrons remain');
const composer = await node('85:2361');
const sendBtn = await node('85:2363');
const navInst = coach.children.filter(n => /B2 \/ Floating Bottom Nav/.test(n.name || ''))[0];
const cbx = composer.absoluteBoundingBox;
const gbx = sendBtn.absoluteBoundingBox;
const nbx = navInst.absoluteBoundingBox;
const gapToNav = Math.round(nbx.y - (cbx.y + cbx.height));
const sendInside = gbx.x >= cbx.x && (gbx.x + gbx.width) <= (cbx.x + cbx.width);
if (gapToNav >= 12 && gapToNav <= 24 && sendInside) {
  pass('Coach: composer ' + gapToNav + ' pt above the nav, send inside the field');
} else fail('Coach: composer gap ' + gapToNav + ' pt, send inside=' + sendInside);
if (!coach.findAll(n => /on-device|enginefallback|bolt/i.test(n.name || '')).length) pass('Coach: helper link row removed');
else fail('Coach: helper link still present');

const sendFrame = await node('1001:95');
const sendGlyph = sendFrame && sendFrame.children[0];
if (!sendFrame || !sendGlyph) fail('Coach: send icon missing');
else {
  const sbb = sendBtn.absoluteBoundingBox;
  const fbb = sendFrame.absoluteBoundingBox;
  const gbb = sendGlyph.absoluteBoundingBox;
  const centre = b => [b.x + b.width / 2, b.y + b.height / 2];
  const [scx, scy] = centre(sbb);
  const [fcx, fcy] = centre(fbb);
  const [gcx, gcy] = centre(gbb);
  const centred = Math.abs(fcx - scx) < 0.51 && Math.abs(fcy - scy) < 0.51 &&
    Math.abs(gcx - scx) < 0.51 && Math.abs(gcy - scy) < 0.51;
  const paint = sendGlyph.strokes[0];
  const white = paint && paint.type === 'SOLID' && paint.color.r === 1 && paint.color.g === 1 && paint.color.b === 1;
  const round = sendGlyph.strokeCap === 'ROUND' && sendGlyph.strokeJoin === 'ROUND';
  const even = Math.round(sendGlyph.width + sendGlyph.strokeWeight) % 2 === 0 &&
    Math.round(sendGlyph.height + sendGlyph.strokeWeight) % 2 === 0;
  const box = Math.round(sendGlyph.width + sendGlyph.strokeWeight) + 'x' + Math.round(sendGlyph.height + sendGlyph.strokeWeight);
  if (centred && white && round && sendGlyph.strokeWeight === 2 && even) {
    pass('Coach: send arrow centred, ' + box + ' stroke box, white, round caps');
  } else {
    fail('Coach: send arrow centred=' + centred + ' white=' + white + ' round=' + round +
      ' weight=' + sendGlyph.strokeWeight + ' even=' + even);
  }
  if (Math.round(sbb.width) === 46 && Math.round(sbb.height) === 46 && Math.round(sendBtn.cornerRadius) === 23) {
    pass('Coach: send button is a 46 pt circle');
  } else fail('Coach: send button ' + Math.round(sbb.width) + 'x' + Math.round(sbb.height) + ' r' + sendBtn.cornerRadius);
}

// 17. Chat thread: dynamic back, in-place depth chips, composer above the safe area
const chat = await node('85:2365');
for (const id of ['1121:27', '1121:29']) {
  const n = await node(id);
  const a = n && n.reactions[0] && n.reactions[0].actions[0];
  if (a && a.type === 'BACK') pass('chat back ' + n.name + ' -> BACK');
  else fail('chat back ' + id + ' -> ' + (a ? a.type : 'none'));
}
const DEPTH = [['Like I\u2019m 12', 'level-12'], ['Standard', 'level-standard'], ['Exam-level', 'level-exam']];
for (const [label] of DEPTH) {
  const hit = chat.children.filter(n => n.name === 'Hit area \u00b7 ' + label)[0];
  const acts = hit && hit.reactions[0] ? hit.reactions[0].actions : [];
  const sets = acts.filter(a => a.type === 'SET_VARIABLE');
  const nodeJumps = acts.filter(a => a.type === 'NODE').length;
  const ownTrue = sets.filter(a => a.variableValue && a.variableValue.value === true);
  const othersFalse = sets.filter(a => a.variableValue && a.variableValue.value === false);
  const pill = chat.children.filter(n => n.name === 'Depth active \u00b7 ' + label)[0];
  const lab = chat.children.filter(n => n.name === 'Depth label active \u00b7 ' + label)[0];
  const hb = hit && hit.absoluteBoundingBox;
  const pb = pill && pill.absoluteBoundingBox;
  const aligned = hb && pb && Math.round(pb.width) === Math.round(hb.width) && Math.round(pb.x) === Math.round(hb.x);
  const bound = pill && pill.boundVariables && pill.boundVariables.visible &&
    lab && lab.boundVariables && lab.boundVariables.visible && ownTrue[0] &&
    pill.boundVariables.visible.id === ownTrue[0].variableId &&
    lab.boundVariables.visible.id === ownTrue[0].variableId;
  if (ownTrue.length === 1 && othersFalse.length === 2 && nodeJumps === 0 && aligned && bound) {
    pass('chat depth chip ' + label + ': exclusive in-place swap, blue pill aligned');
  } else {
    fail('chat depth chip ' + label + ': true=' + ownTrue.length + ' false=' + othersFalse.length +
      ' jumps=' + nodeJumps + ' aligned=' + aligned + ' bound=' + bound);
  }
}
const chatBar = await node('85:2388');
const chatSend = await node('1983:479');
const chatBb = chat.absoluteBoundingBox;
const barBottom = Math.round(chatBar.absoluteBoundingBox.y - chatBb.y + chatBar.height);
const sendBox = chatSend.absoluteBoundingBox;
const sendInsideBar = sendBox.y >= chatBar.absoluteBoundingBox.y &&
  sendBox.y + sendBox.height <= chatBar.absoluteBoundingBox.y + chatBar.height;
if (barBottom === 810 && sendInsideBar) pass('chat composer bottom at 810 pt (34 pt safe area), send inside');
else fail('chat composer bottom ' + barBottom + ', send inside=' + sendInsideBar);
if (!(await node('1001:98'))) pass('chat: orphan send icon removed');
else fail('chat: orphan send icon still present');

// 18. a hotspot that paints nothing is click-through, so every hotspot must have paint
let deadHotspots = 0;
for (const n of page.findAll(x => (x.reactions || []).length > 0)) {
  if (!n.visible) continue;
  const paints = (n.fills || []).length + (n.strokes || []).length;
  const kids = ('children' in n) ? n.children.length : 0;
  if (paints === 0 && kids === 0) {
    deadHotspots++;
    if (deadHotspots <= 5) out.push('DEAD  hotspot without paint: ' + n.id + ' ' + JSON.stringify(n.name));
  }
}
if (deadHotspots) failures += deadHotspots;
else pass('every hotspot paints, so none are click-through');
const a11yBack = await node('988:244');
if (a11yBack && Math.round(a11yBack.width) === 44 && Math.round(a11yBack.height) === 44 && a11yBack.fills.length) {
  pass('a11y back: 44x44 hit area with paint and BACK');
} else fail('a11y back hit area is not a painted 44x44 target');

// 19. Group chat: WhatsApp-style timestamps, read receipts, typing line
// Bubbles are vertical auto-layout frames of Sender / Message / Meta, so the Meta row is
// checked as a real layout rather than as free-floating text.
const group = await node('163:75');
const hexOf = v => '#' + [v.r, v.g, v.b].map(x => Math.round(x * 255).toString(16).padStart(2, '0')).join('').toUpperCase();
const GB = [['Sara', false, '#1E293B'], ['You', true, '#0B2B4A'], ['Ali', false, '#1E293B']];
for (const [who, outbound, wantFill] of GB) {
  const b = group.children.filter(n => n.name === 'Bubble \u00b7 ' + who)[0];
  if (!b) { fail('group chat: bubble ' + who + ' missing'); continue; }
  const problems = [];
  const bb = b.absoluteBoundingBox;
  const fill = (b.fills || []).filter(f => f.visible !== false)[0];
  if (!fill || hexOf(fill.color) !== wantFill) problems.push('fill ' + (fill ? hexOf(fill.color) : 'none'));
  if (b.layoutMode !== 'VERTICAL') problems.push('bubble is not an auto-layout');
  const meta = b.children.filter(c => c.name === 'Meta')[0];
  if (!meta) problems.push('no Meta row');
  else {
    if (meta.layoutMode !== 'HORIZONTAL' || meta.primaryAxisAlignItems !== 'MAX') problems.push('meta row not right-aligned');
    const times = meta.children.filter(c => c.type === 'TEXT' && /^[0-9]{1,2}:[0-9]{2}$/.test(c.characters || ''));
    if (times.length !== 1) problems.push(times.length + ' timestamps');
    else {
      const t = times[0];
      const tb = t.absoluteBoundingBox;
      if (t.fontSize !== 11) problems.push('timestamp ' + t.fontSize + 'pt');
      if (!t.fills[0] || hexOf(t.fills[0].color) !== '#94A3B8') problems.push('timestamp colour');
      if (tb.y < bb.y || tb.y + tb.height > bb.y + bb.height) problems.push('timestamp outside bubble');
      if (tb.x + tb.width > bb.x + bb.width - 6) problems.push('timestamp overflows');
    }
    const rr = meta.children.filter(c => c.name === 'Read receipt')[0];
    if (outbound) {
      if (!rr) problems.push('read receipt missing');
      else {
        if ((rr.fills || []).length) problems.push('receipt frame paints ' + hexOf(rr.fills[0].color));
        const ticks = rr.children.filter(c => c.type === 'VECTOR');
        if (ticks.length !== 2) problems.push(ticks.length + ' ticks, expected 2');
        for (const tk of ticks) {
          if (!tk.strokes || !tk.strokes.length) problems.push('tick is not stroked');
          else if (hexOf(tk.strokes[0].color) !== '#0A84FF') problems.push('tick colour ' + hexOf(tk.strokes[0].color));
        }
      }
    } else if (rr) problems.push('unexpected read receipt');
  }
  if (problems.length) fail('group bubble ' + who + ': ' + problems.join('; '));
  else pass('group bubble ' + who + ': ' + wantFill + ', 11pt timestamp right-aligned' + (outbound ? ' + blue double ticks' : ''));
}
const gTyping = group.children.filter(n => n.name === 'Typing indicator')[0];
const gDots = group.children.filter(n => /^Typing dot/.test(n.name || ''));
const gBar = await node('163:101');
if (gTyping && gDots.length === 3 &&
    gTyping.absoluteBoundingBox.y + gTyping.height < gBar.absoluteBoundingBox.y - 8) {
  pass('group chat: typing indicator ' + Math.round(gBar.absoluteBoundingBox.y - (gTyping.absoluteBoundingBox.y + gTyping.height)) + ' pt above the input');
} else fail('group chat: typing indicator missing or too close to the input');

// 20. Roster header + footer alignment
const R102 = await node('85:2574');
const R102b = R102.absoluteBoundingBox;
const relX102 = n => Math.round(n.absoluteBoundingBox.x - R102b.x);
const relY102 = n => Math.round(n.absoluteBoundingBox.y - R102b.y);
const head102 = R102.children.filter(n => /^Header/.test(n.name || ''))[0];
if (!head102) fail('roster: header frame missing');
else {
  if (head102.layoutMode !== 'HORIZONTAL' || head102.counterAxisAlignItems !== 'CENTER') {
    fail('roster header: not a horizontally centred auto-layout');
  } else if (relX102(head102) !== 28 || relY102(head102) !== 52 || Math.round(head102.absoluteBoundingBox.width) !== 334) {
    fail('roster header: off the 28pt margin or wrong width');
  } else pass('roster header: horizontal auto-layout at 28,52, 334 wide');

  const chip102 = head102.children.filter(n => /44pt target/.test(n.name || ''))[0];
  const title102 = head102.children.filter(n => n.type === 'TEXT')[0];
  const chev102 = chip102 && chip102.children.filter(n => n.type === 'FRAME')[0];
  if (!chip102 || !chev102) fail('roster header: 44x44 back target missing');
  else {
    const w = Math.round(chip102.absoluteBoundingBox.width), h = Math.round(chip102.absoluteBoundingBox.height);
    if (w !== 44 || h !== 44) fail('roster header: back target is ' + w + 'x' + h);
    else pass('roster header: back target is 44x44');

    const cb = chip102.absoluteBoundingBox, vb = chev102.absoluteBoundingBox;
    const dx = (cb.x + cb.width / 2) - (vb.x + vb.width / 2);
    const dy = (cb.y + cb.height / 2) - (vb.y + vb.height / 2);
    if (Math.abs(dx) > 1 || Math.abs(dy) > 1) fail('roster header: chevron off-centre by ' + dx.toFixed(1) + '/' + dy.toFixed(1));
    else pass('roster header: chevron centred in its target');

    const tb = title102.absoluteBoundingBox;
    const dTitle = (tb.y + tb.height / 2) - (cb.y + cb.height / 2);
    if (Math.abs(dTitle) > 1) fail('roster header: title off-centre by ' + dTitle.toFixed(1));
    else pass('roster header: title centre matches the back target');
    if (relX102(title102) < relX102(chip102) + 44) fail('roster header: title overlaps the back target');
    else pass('roster header: title clears the back target');

    if (chip102.children[0].reactions[0] && chip102.children[0].reactions[0].actions[0].type === 'BACK') {
      pass('roster header: back target still navigates back');
    } else fail('roster header: back navigation lost');
  }
  const search102 = await node('85:2583');
  const rhythm = relY102(search102) - (relY102(head102) + 44);
  if (rhythm !== 24) fail('roster header: ' + rhythm + ' pt to the search bar, expected 24');
  else pass('roster header: 24 pt rhythm into the search bar');
}

const foot102 = R102.children.filter(n => /^Footer actions/.test(n.name || ''))[0];
if (!foot102) fail('roster: footer frame missing');
else if (foot102.layoutMode !== 'VERTICAL' || foot102.children.length !== 2) {
  fail('roster footer: should be a two-child vertical auto-layout');
} else {
  const b102 = foot102.children;
  const gap102 = relY102(b102[1]) - (relY102(b102[0]) + Math.round(b102[0].absoluteBoundingBox.height));
  if (gap102 < 12 || gap102 > 16) fail('roster footer: ' + gap102 + ' pt between buttons, expected 12-16');
  else pass('roster footer: ' + gap102 + ' pt between the two actions');
  const xs102 = b102.map(relX102), ws102 = b102.map(b => Math.round(b.absoluteBoundingBox.width));
  if (new Set(xs102).size !== 1 || new Set(ws102).size !== 1) {
    fail('roster footer: buttons disagree on left edge or width (' + xs102.join('/') + ' ' + ws102.join('/') + ')');
  } else if (xs102[0] !== 28 || ws102[0] !== 334) {
    fail('roster footer: buttons are x=' + xs102[0] + ' w=' + ws102[0] + ', expected 28/334');
  } else pass('roster footer: both actions share x=28 and 334 pt width');
  if (xs102[0] + ws102[0] > 362) fail('roster footer: buttons overflow the 362 pt right edge');
  else pass('roster footer: column stays inside the 28 pt margins');
  for (const b of b102) {
    const bg = b.children.filter(n => n.type === 'RECTANGLE')[0];
    const lab = b.children.filter(n => n.type === 'TEXT')[0];
    const dx0 = Math.round(bg.absoluteBoundingBox.x - b.absoluteBoundingBox.x);
    const dy0 = Math.round(bg.absoluteBoundingBox.y - b.absoluteBoundingBox.y);
    if (dx0 !== 0 || dy0 !== 0) fail('roster footer ' + b.name + ': background offset ' + dx0 + ',' + dy0);
    else pass('roster footer ' + b.name.replace('Button \u00b7 ', '') + ': background pinned to 0,0');
    const dl = (lab.absoluteBoundingBox.y + lab.absoluteBoundingBox.height / 2) - (b.absoluteBoundingBox.y + 25);
    if (Math.abs(dl) > 1) fail('roster footer ' + b.name + ': label off-centre by ' + dl.toFixed(1));
    else if (lab.textAlignHorizontal !== 'CENTER') fail('roster footer ' + b.name + ': label not centred');
    else pass('roster footer ' + b.name.replace('Button \u00b7 ', '') + ': label centred both ways');
  }
}

// 21. Library material tiles: visible file-type glyphs in 32pt containers
const lum21 = c => {
  const f = v => { v /= 255; return v <= 0.03928 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4); };
  return 0.2126 * f(c.r * 255) + 0.7152 * f(c.g * 255) + 0.0722 * f(c.b * 255);
};
const ratio21 = (a, b) => {
  const l1 = lum21(a), l2 = lum21(b), hi = Math.max(l1, l2), lo = Math.min(l1, l2);
  return (hi + 0.05) / (lo + 0.05);
};
const over21 = (fg, a, bg) => ({ r: fg.r * a + bg.r * (1 - a), g: fg.g * a + bg.g * (1 - a), b: fg.b * a + bg.b * (1 - a) });
const CARD21 = { r: 17 / 255, g: 26 / 255, b: 43 / 255 };
const LIB21 = [
  ['Lecture 4 - Trees.pdf', '85:579', '894:75', true, 'PDF'],
  ['Chem notes', '85:585', '894:77', true, 'Notes'],
  ['Linear slides', '85:591', '894:79', false, 'Slides'],
  ['Summary - Trees', '85:597', '894:81', true, 'Summary']
];
for (const [label, bgId, iconId, downloaded, kind] of LIB21) {
  const bg = await node(bgId);
  const icon = await node(iconId);
  const vec = icon.children.filter(c => c.type === 'VECTOR')[0];
  if (!vec) { fail('library tile ' + label + ': no glyph'); continue; }
  const tb = bg.absoluteBoundingBox, ib = icon.absoluteBoundingBox, vb = vec.absoluteBoundingBox;
  const fill = bg.fills[0];
  const alpha = (bg.opacity === undefined ? 1 : bg.opacity) * (fill.opacity === undefined ? 1 : fill.opacity);
  const cr = ratio21(vec.fills[0].color, over21(fill.color, alpha, CARD21));
  const problems = [];
  if (Math.round(tb.width) !== 32 || Math.round(tb.height) !== 32) problems.push('tile ' + tb.width + 'x' + tb.height);
  if (bg.cornerRadius !== 8) problems.push('radius ' + bg.cornerRadius);
  if (Math.round(ib.width) !== 18 || Math.round(ib.height) !== 18) problems.push('glyph box ' + ib.width + 'x' + ib.height);
  if (Math.round(ib.x - tb.x) !== 7 || Math.round(ib.y - tb.y) !== 7) problems.push('inset ' + Math.round(ib.x - tb.x) + ',' + Math.round(ib.y - tb.y));
  if (Math.abs((tb.x + 16) - (vb.x + vb.width / 2)) > 1 || Math.abs((tb.y + 16) - (vb.y + vb.height / 2)) > 1) problems.push('artwork not centred');
  if (cr < 3) problems.push('glyph barely visible at ' + cr.toFixed(1) + ':1');
  if (kind !== 'Summary' && vec.vectorPaths.length && vec.vectorPaths[0].windingRule !== 'EVENODD') {
    problems.push('cut-out bars need EVENODD, got ' + vec.vectorPaths[0].windingRule);
  }
  if (hexOf(fill.color) !== (downloaded ? '#34D399' : '#263149')) problems.push('tile colour ' + hexOf(fill.color));
  if (problems.length) fail('library tile ' + label + ': ' + problems.join('; '));
  else pass('library tile ' + label + ': ' + hexOf(fill.color) + (alpha < 1 ? ' at ' + Math.round(alpha * 100) + '%' : '') +
    ', glyph ' + hexOf(vec.fills[0].color) + ' ' + cr.toFixed(1) + ':1, 18pt box centred in 32');
}
// no 32pt tile anywhere may hide its glyph by painting it the same colour
let ghostGlyphs = 0, checkedGlyphs = 0;
for (const tile of page.findAll(n => n.type === 'RECTANGLE' &&
    Math.round(n.absoluteBoundingBox.width) === 32 && Math.round(n.absoluteBoundingBox.height) === 32)) {
  const parent = tile.parent;
  if (!parent || !parent.children) continue;
  const tb = tile.absoluteBoundingBox;
  const cands = parent.children.flatMap(c => c.type === 'VECTOR' ? [c] : (c.children || []).filter(g => g.type === 'VECTOR'));
  for (const vec of cands) {
    const vb = vec.absoluteBoundingBox;
    if (Math.abs(vb.x + vb.width / 2 - (tb.x + 16)) > 14 || Math.abs(vb.y + vb.height / 2 - (tb.y + 16)) > 14) continue;
    if (!tile.fills[0] || !vec.fills[0]) continue;
    checkedGlyphs++;
    const a = (tile.opacity === undefined ? 1 : tile.opacity) * (tile.fills[0].opacity === undefined ? 1 : tile.fills[0].opacity);
    if (ratio21(vec.fills[0].color, over21(tile.fills[0].color, a, CARD21)) < 2) ghostGlyphs++;
  }
}
if (ghostGlyphs) fail('tiles painting a glyph the same colour as themselves: ' + ghostGlyphs + ' of ' + checkedGlyphs);
else pass('every 32pt tile glyph is visible against its own tile (' + checkedGlyphs + ' checked)');

// 22. Course Detail material tiles carry the same file-type glyphs
const CD22 = [
  ['Lecture 4 - Trees.pdf', '85:454', 'PDF'],
  ['Linked Lists notes', '85:458', 'Notes'],
  ['Sorting algorithms', '85:462', 'Slides'],
  ['Graph traversal', '85:466', 'PDF']
];
const CDscreen22 = await node('85:439');
for (const [label, tileId, kind] of CD22) {
  const tile = await node(tileId);
  const tb = tile.absoluteBoundingBox;
  const box = CDscreen22.children.filter(n => /^Type icon/.test(n.name || '') &&
    Math.round(n.absoluteBoundingBox.x) === Math.round(tb.x + 7) &&
    Math.round(n.absoluteBoundingBox.y) === Math.round(tb.y + 7))[0];
  const vec = box && box.children.filter(c => c.type === 'VECTOR')[0];
  const problems = [];
  if (Math.round(tb.width) !== 32 || Math.round(tb.height) !== 32) problems.push('tile ' + tb.width + 'x' + tb.height);
  if (tile.cornerRadius !== 8) problems.push('radius ' + tile.cornerRadius);
  if (!vec) problems.push('no file-type glyph');
  else {
    if (Math.round(box.absoluteBoundingBox.width) !== 18) problems.push('glyph box ' + box.absoluteBoundingBox.width);
    const vb = vec.absoluteBoundingBox;
    if (Math.abs((tb.x + 16) - (vb.x + vb.width / 2)) > 1 || Math.abs((tb.y + 16) - (vb.y + vb.height / 2)) > 1) problems.push('glyph off-centre');
    if (ratio21(vec.fills[0].color, tile.fills[0].color) < 3) problems.push('glyph barely visible');
    if (!vec.strokes || vec.strokes.length === 0) pass('course tile ' + label + ': ' + kind + ' glyph, no stray stroke');
    else problems.push('stray stroke on the glyph');
    if (vec.vectorPaths.length && vec.vectorPaths[0].windingRule !== 'EVENODD') problems.push('winding ' + vec.vectorPaths[0].windingRule);
  }
  if (problems.length) fail('course tile ' + label + ': ' + problems.join('; '));
}

out.push('SUMMARY checks failed=' + failures);
return out.join('\n');
