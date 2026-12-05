// figma-nav-audit.js - prove the bottom nav is one component, placed correctly everywhere.
//
// WHY
//   Twelve screens used to carry a hand-built bar each: some a full-width 390 pt panel, some a
//   358 pt pill, with icons, labels and hit areas duplicated layer by layer. They drifted
//   (53 pt vs 82 pt tall, 60% vs 100% inactive icons, seven different active colours). The nav
//   is now the `B2 / Floating Bottom Nav` component set on page 1, one instance per screen.
//   This script is the evidence: it checks the master's contract and every instance.
//
//   node tools/figma-cli.js script uzTHnydXGeZSmImS5k2cLv tools/figma-nav-audit.js "nav audit"
const out = [];
let failures = 0;
const fail = msg => { failures++; out.push('FAIL  ' + msg); };
const pass = msg => out.push('PASS  ' + msg);

// Active tab per screen, taken from the pre-component census (the icon named "(active)").
const EXPECT = {
  '85:236': 'Home', '85:285': 'Profile', '85:394': 'Home', '85:565': 'Library',
  '85:800': 'Study', '85:2237': 'Progress', '85:2291': 'Progress', '85:2336': 'Study',
  '1142:2': 'Progress', '1152:2': 'Progress', '1159:2': 'Progress', '1159:96': 'Progress'
};
const TABS = ['Home', 'Library', 'Study', 'Progress', 'Profile'];

const dsPage = await figma.getNodeByIdAsync('1:2');
await dsPage.loadAsync();
await figma.setCurrentPageAsync(dsPage);

const set = dsPage.findAll(n => n.type === 'COMPONENT_SET' && n.name === 'B2 / Floating Bottom Nav')[0];
if (!set) {
  fail('component set "B2 / Floating Bottom Nav" not found on page 1');
} else {
  const variants = set.children.filter(n => n.type === 'COMPONENT');
  const props = Object.keys(set.variantGroupProperties || {});
  if (props.join() !== 'Active') fail('variant property is ' + JSON.stringify(props) + ', expected ["Active"]');
  else pass('set ' + set.id + ' has the Active property');
  if (variants.length !== 5) fail('set has ' + variants.length + ' variants, expected 5');
  else pass('set has 5 variants');
  for (const tab of TABS) {
    const c = variants.filter(v => v.name === 'Active=' + tab)[0];
    if (!c) { fail('missing variant Active=' + tab); continue; }
    const glass = c.children.filter(n => /^Glass surface/.test(n.name || ''))[0];
    const edge = c.children.filter(n => /^Top refraction edge/.test(n.name || ''))[0];
    const zones = c.children.filter(n => /^Tab zone · /.test(n.name || ''));
    const labels = c.findAll(n => /^Tab label · /.test(n.name || ''));
    const problems = [];
    if (Math.round(c.width) !== 358 || Math.round(c.height) !== 82) problems.push('frame ' + Math.round(c.width) + 'x' + Math.round(c.height));
    if (!glass) problems.push('no glass rectangle');
    else {
      if (Math.round(glass.width) !== 358 || Math.round(glass.height) !== 82) problems.push('glass ' + Math.round(glass.width) + 'x' + Math.round(glass.height));
      if (glass.cornerRadius !== 24) problems.push('glass radius ' + glass.cornerRadius);
      if (!(glass.effects || []).some(e => e.type === 'BACKGROUND_BLUR' && e.radius === 25)) problems.push('no 25 px background blur');
      const g = (glass.fills || [])[0];
      if (!g || g.type !== 'GRADIENT_LINEAR') problems.push('glass fill is not the linear gradient');
    }
    if (!edge) problems.push('no rim-light vector');
    else {
      if (!edge.visible) problems.push('rim light hidden');
      if (edge.type !== 'VECTOR') problems.push('rim light is ' + edge.type + ', must be an arc VECTOR');
    }
    if (zones.length !== 5) problems.push(zones.length + ' tab zones');
    if (labels.length !== 5) problems.push(labels.length + ' tab labels');
    if (problems.length) fail('Active=' + tab + ': ' + problems.join('; '));
    else pass('Active=' + tab + ' - 358x82, glass r24 + blur25, arc rim, 5 zones, 5 labels');
  }
}

const page = await figma.getNodeByIdAsync('83:2');
await page.loadAsync();
await figma.setCurrentPageAsync(page);

const instances = page.findAll(n => n.type === 'INSTANCE' && n.name && n.name.indexOf('B2 / Floating Bottom Nav') === 0);
const byScreen = {};
for (const i of instances) {
  const top = i.parent;
  byScreen[top.id] = (byScreen[top.id] || []).concat([i]);
}

for (const screenId of Object.keys(EXPECT)) {
  const expected = EXPECT[screenId];
  const s = await figma.getNodeByIdAsync(screenId);
  if (!s) { fail(screenId + ' not found'); continue; }
  const sb = s.absoluteBoundingBox;
  const list = byScreen[screenId] || [];
  if (list.length !== 1) { fail(s.name + ': ' + list.length + ' instances, expected 1'); continue; }
  const inst = list[0];
  const b = inst.absoluteBoundingBox;
  const variant = inst.mainComponent ? inst.mainComponent.name : '?';
  const problems = [];
  if (variant !== 'Active=' + expected) problems.push('variant ' + variant + ', expected Active=' + expected);
  if (Math.round(b.width) !== 358 || Math.round(b.height) !== 82) problems.push(Math.round(b.width) + 'x' + Math.round(b.height));
  if (Math.round(b.x - sb.x) !== 16) problems.push('x' + Math.round(b.x - sb.x));
  if (Math.round(b.y - sb.y) !== 742) problems.push('y' + Math.round(b.y - sb.y));
  const leftover = s.findAll(n => {
    const nb = n.absoluteBoundingBox;
    if (!nb || nb.y - sb.y < 735) return false;
    let p = n.parent;
    while (p && p.type !== 'PAGE') {
      if (p.id === inst.id) return false;
      p = p.parent;
    }
    return /^(Tab zone|Tab icon|Hit area · )/.test(n.name || '') ||
      /^(Home|Library|Study|Progress|Profile)$/.test(n.name || '');
  });
  if (leftover.length) problems.push(leftover.length + ' orphan nav layers');
  const wired = inst.findAll(n => (n.reactions || []).length > 0).length;
  if (wired !== 12) problems.push(wired + '/12 prototype links');
  if (problems.length) fail(s.name + ': ' + problems.join('; '));
  else pass(s.name + ' - ' + variant + ' 358x82 @16,742, 12 links, no orphans');

  // Content that now sits in the band the raised bar occupies (742..824). The glass is
  // translucent by design, but a static frame whose row or button ends under it reads as
  // clipped, so it is reported rather than silently re-spaced.
  const overlap = s.children.filter(n => {
    const nb = n.absoluteBoundingBox;
    if (!nb) return false;
    if (n.type === 'ELLIPSE' || n.id === inst.id) return false;
    if (/hit/i.test(n.name || '')) return false;
    const top = nb.y - sb.y;
    const bottom = top + nb.height;
    return bottom > 742 && top < 824 && nb.x - sb.x + nb.width > 16 && nb.x - sb.x < 374;
  }).map(n => n.name + ' ends ' + Math.round(n.absoluteBoundingBox.y + n.absoluteBoundingBox.height - sb.y));
  if (overlap.length) out.push('WARN  ' + s.name + ': content in the nav band - ' + overlap.join('; '));
}

if (Object.keys(byScreen).length !== Object.keys(EXPECT).length) {
  fail('nav instances live on ' + Object.keys(byScreen).length + ' screens, expected ' + Object.keys(EXPECT).length);
}

out.push('SUMMARY screens=' + Object.keys(EXPECT).length + ' instances=' + instances.length + ' failures=' + failures);
return out.join('\n');
