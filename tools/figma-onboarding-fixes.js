// figma-onboarding-fixes.js - the three defects found in the P6-2 playtest.
//
//   node tools/figma-cli.js script uzTHnydXGeZSmImS5k2cLv tools/figma-onboarding-fixes.js "onboarding fixes"
//
// 1. "SF" on the splash is LEFT-aligned inside a 72 px box, so it renders off-centre. Centre it.
// 2. "Next" on 02/03 is left-aligned inside its 110 px button box. Centre it.
// 3. Onboarding 02–04 have a forward exit (Skip / Get started) and NOTHING backwards: from "Upload
//    anything" a reader cannot return to the logo. Add a chevron-left + 44x44 hit area at top-left,
//    wired to the previous screen, copying the transition properties of the Skip link so it behaves
//    like every other link in the file.
//
// Idempotent: the back control is created only if a node named "Back" is absent on that screen.
const APPLY = true;
const PREV = { '02': '01', '03': '02', '04': '03' };
const ICON = c => `<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24"><path d="M15 5 L8 12 L15 19" fill="none" stroke="${c}" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/></svg>`;
const hexOf = c => '#' + [c.r, c.g, c.b].map(v => Math.round(v * 255).toString(16).padStart(2, '0')).join('');

const out = { centred: [], backAdded: [], skipped: [], notes: [] };

for (const cfg of [{ page: '83:2', sec: '524:2', pre: 'DARK_', re: /^DARK_(\d{2})/, label: 'Dark' },
                   { page: '1:4', sec: '212:2', pre: '', re: /^(\d{2})[a-z]?_/, label: 'Light' }]) {
  const page = await figma.getNodeByIdAsync(cfg.page);
  await figma.setCurrentPageAsync(page);
  const sec = await figma.getNodeByIdAsync(cfg.sec);
  const byNum = {};
  for (const s of sec.children) {
    if (s.type !== 'FRAME') continue;
    const m = s.name.match(cfg.re);
    if (m && !byNum[m[1]]) byNum[m[1]] = s;
  }

  for (const num of ['01', '02', '03', '04']) {
    const s = byNum[num];
    if (!s) { out.skipped.push(cfg.label + ' ' + num + ' missing'); continue; }
    const sb = s.absoluteBoundingBox;

    // (1) and (2): centre labels that sit in a box of their own
    for (const t of s.findAll(n => n.type === 'TEXT')) {
      const txt = t.characters.trim();
      if (!(txt === 'SF' || txt === 'Next')) continue;
      if (t.textAlignHorizontal === 'CENTER') { out.skipped.push(cfg.label + ' ' + num + ' "' + txt + '" already centred'); continue; }
      if (APPLY) { try { t.textAlignHorizontal = 'CENTER'; } catch (e) { out.notes.push('align failed ' + t.id); continue; } }
      out.centred.push(cfg.label + ' ' + num + ' "' + txt + '" centred in its ' + Math.round(t.width) + 'px box');
    }

    // (3): a way back, for every onboarding page after the first
    if (!PREV[num]) continue;
    if (s.findOne(n => /^Back$|^Hit area · Back$/.test(n.name))) { out.skipped.push(cfg.label + ' ' + num + ' already has a back control'); continue; }

    // a donor reaction, so the transition matches the rest of the file
    const donor = s.findAll(n => n.reactions && n.reactions.length)[0];
    if (!donor) { out.notes.push(cfg.label + ' ' + num + ' no donor reaction'); continue; }
    let reaction;
    try { reaction = JSON.parse(JSON.stringify(donor.reactions[0])); } catch (e) { out.notes.push('clone failed'); continue; }
    for (const a of (reaction.actions || [])) a.destinationId = byNum[PREV[num]].id;

    // colour: whatever the screen's Skip / primary label uses
    const ref = s.findAll(n => n.type === 'TEXT' && /^(Skip|Get started|Back)$/i.test(n.characters.trim()))[0];
    const f = ref && (ref.fills || []).find(x => x.type === 'SOLID');
    const colour = f ? hexOf(f.color) : (cfg.label === 'Dark' ? '#f1f5f9' : '#0f172a');

    if (!APPLY) { out.backAdded.push(cfg.label + ' ' + num + ' WOULD add back -> ' + PREV[num]); continue; }

    const hit = figma.createRectangle();
    hit.name = 'Hit area · Back';
    hit.fills = [{ type: 'SOLID', color: { r: 1, g: 1, b: 1 }, opacity: 0.01 }];
    s.appendChild(hit);
    hit.resize(44, 44);
    hit.x = 16; hit.y = 52;
    try { hit.reactions = [reaction]; } catch (e) { hit.remove(); out.notes.push('reaction failed ' + num); continue; }

    let icon;
    try { icon = figma.createNodeFromSvg(ICON(colour)); } catch (e) { out.notes.push('svg failed ' + num); continue; }
    icon.name = 'Icon · chevron-left';
    s.appendChild(icon);
    icon.resize(24, 24);
    icon.x = 26; icon.y = 62;

    s.insertChild(0, hit);
    s.insertChild(1, icon);
    out.backAdded.push(cfg.label + ' ' + num + ' back -> DARK_' + PREV[num] + ' (chevron ' + colour + ', hit 44x44 at 16,52)');
  }
}
return out;
