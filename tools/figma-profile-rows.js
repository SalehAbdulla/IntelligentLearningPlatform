// figma-profile-rows.js - verify the Profile settings rows are full-width tap targets.
//
// WHY
//   DARK_16's list looked interactive (card, label, chevron) but had no reactions at all, so
//   every row was a dead end in the prototype. Each row is now wired on four nodes - the card,
//   the label, the chevron and an added `Hit area · <row>` rectangle that spans 358 pt from
//   x 16, wider than the 334 pt card - so a tap anywhere in the row's band navigates.
//
// DESTINATIONS are the pairings DARK_18 Settings already uses, so the two screens agree:
//   Profile details -> DARK_17_Profile_Edit            (85:339)
//   Notifications   -> DARK_19_Settings_Notifications  (936:1158)
//   Accessibility   -> DARK_20_Settings_Accessibility  (936:1210)
//   Language        -> DARK_21_Settings_Language       (936:1258)
//   Subscription    -> DARK_174_Subscription_Manage_Monthly (359:246)
//
//   node tools/figma-cli.js script uzTHnydXGeZSmImS5k2cLv tools/figma-profile-rows.js "profile rows"
const out = [];
const EXPECT = {
  'Profile details': '85:339',
  'Notifications': '936:1158',
  'Accessibility': '936:1210',
  'Language': '936:1258',
  'Subscription': '359:246'
};
let failures = 0;

const page = await figma.getNodeByIdAsync('83:2');
await page.loadAsync();
await figma.setCurrentPageAsync(page);
const s = await figma.getNodeByIdAsync('85:285');   // DARK_16_Profile_View
const sb = s.absoluteBoundingBox;

for (const label of Object.keys(EXPECT)) {
  const dest = EXPECT[label];
  const hit = s.children.filter(n => n.name === 'Hit area · ' + label)[0];
  const text = s.children.filter(n => n.type === 'TEXT' && n.characters === label)[0];
  if (!hit || !text) { failures++; out.push('FAIL  ' + label + ' - ' + (!hit ? 'no hit area' : 'no label')); continue; }
  const hb = hit.absoluteBoundingBox;
  const rect = s.children.filter(n => n.type === 'RECTANGLE' && n.id !== hit.id &&
    Math.round(n.absoluteBoundingBox.width) === 334 &&
    n.absoluteBoundingBox.y <= hb.y && n.absoluteBoundingBox.y + n.absoluteBoundingBox.height >= hb.y + hb.height)[0];
  const chevron = s.children.filter(n => n.type === 'FRAME' && /chevron-right/.test(n.name) &&
    Math.abs((n.absoluteBoundingBox.y + n.absoluteBoundingBox.height / 2) - (hb.y + hb.height / 2)) < 10)[0];
  const nodes = [hit, rect, text, chevron].filter(Boolean);
  const wrong = nodes.filter(n => {
    const a = (n.reactions || [])[0];
    return !a || !a.actions || !a.actions[0] || a.actions[0].destinationId !== dest;
  });
  const problems = [];
  if (nodes.length !== 4) problems.push(nodes.length + '/4 nodes');
  if (Math.round(hb.width) !== 358) problems.push('hit ' + Math.round(hb.width) + ' pt');
  if (Math.round(hb.x - sb.x) !== 16) problems.push('hit x' + Math.round(hb.x - sb.x));
  if (Math.round(hb.height) !== 50) problems.push('hit ' + Math.round(hb.height) + ' pt tall');
  if (wrong.length) problems.push('unwired: ' + wrong.map(n => n.name).join(', '));
  if (s.children.indexOf(hit) <= s.children.indexOf(rect)) problems.push('hit area under the card');
  if (problems.length) { failures++; out.push('FAIL  ' + label + ' - ' + problems.join('; ')); }
  else out.push('PASS  ' + label + ' -> ' + dest + ' - 358x50 @x16 y' + Math.round(hb.y - sb.y) + ', 4/4 nodes wired');
}

out.push('SUMMARY rows=5 failures=' + failures);
return out.join('\n');
