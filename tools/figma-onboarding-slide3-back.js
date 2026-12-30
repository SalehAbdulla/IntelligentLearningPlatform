// figma-onboarding-slide3-back.js - make the back arrow on "Your data stays yours" deterministic.
//
//   node tools/figma-cli.js script uzTHnydXGeZSmImS5k2cLv tools/figma-onboarding-slide3-back.js "slide 3 back"
//
// MEASURED 14 Nov 2026 on DARK_04_Onboarding_AIPrivacy (84:69), the screen headed "Your data stays yours":
//
//   · the 44x44 "Hit area · Back" at (16, 50) and the 24 pt chevron at (26, 60) BOTH carry ON_CLICK -> BACK.
//   · BACK is a history pop, so it is only right when the reader walked the chain to get here. Two real entry
//     paths break it, and both are what "the back arrow goes to an unrelated screen" looks like:
//       a) presenting slide 3 directly (Play on the selected frame, or a marker tapping the screen) starts with
//          no history, so the arrow does nothing at all;
//       b) until 14 Nov, Create account's back arrow was a FIXED link to 84:69. A reader who arrived that way
//          and pressed back again popped the entry that had pushed Create account - i.e. "back" went FORWARD
//          into the account screen. That entry point is now dynamic (85:2 -> BACK), which closes this path,
//          but the fragility is the same: a history pop can land anywhere the reader has been, and a fixed
//          link is the only thing that cannot be wrong from any entry point.
//   · DARK_04 has exactly ONE predecessor in the file: every inbound link (five, all on DARK_03) comes from
//     DARK_03 (84:42). So an explicit destination is unambiguous - and it is the pattern DARK_03 already
//     uses for its own arrow (84:42 -> 84:24, PUSH RIGHT 0.3 s EASE_IN_AND_OUT). Slide 4 now matches.
//
// This script re-points every back entry on 84:69 to 84:42 with that exact transition, and enforces the
// 44x44 target: a smaller target is grown around the 24 pt chevron and the pair stays centred on the
// onboarding header row (centre y 72). Nothing else on the screen is touched.
//
// Idempotent: a control that already navigates to 84:42 is reported, not rewritten.
const APPLY = true;

const PAGE = '83:2';
const SLIDE = '84:69';          // DARK_04_Onboarding_AIPrivacy, "Your data stays yours"
const PREDECESSOR = '84:42';    // DARK_03_Onboarding_HowItWorks
const HEADER_CENTRE_Y = 72;     // the onboarding header row is 44 pt tall and centred on 72

const out = { changed: [], alreadyCorrect: [], geometry: [], verified: [], problems: [] };

const page = await figma.getNodeByIdAsync(PAGE);
await figma.setCurrentPageAsync(page);
const slide = await figma.getNodeByIdAsync(SLIDE);
const prev = await figma.getNodeByIdAsync(PREDECESSOR);
if (!slide || !prev) return { error: 'slide or predecessor missing', slide: !!slide, prev: !!prev };

const sb = slide.absoluteBoundingBox;
const rel = n => {
  const b = n.absoluteBoundingBox;
  return b ? [Math.round(b.x - sb.x), Math.round(b.y - sb.y), Math.round(b.width), Math.round(b.height)] : null;
};
const actionOn = n => (((n.reactions || [])[0] || {}).actions || [])[0] || null;

// the transition is cloned from DARK_03's own back arrow, so slide 3 and slide 4 animate identically
const donor = prev.findOne(n => /^Hit area · Back$/.test(n.name));
if (!donor || !(donor.reactions || []).length) return { error: 'DARK_03 has no wired back arrow to copy' };
const reaction = JSON.parse(JSON.stringify(donor.reactions[0]));
for (const a of reaction.actions || []) {
  a.destinationId = PREDECESSOR;
  a.navigation = 'NAVIGATE';
}
if (reaction.action) {
  reaction.action.destinationId = PREDECESSOR;
  reaction.action.navigation = 'NAVIGATE';
}
if (reaction.trigger) reaction.trigger.type = 'ON_CLICK';

// every entry that claims to go back: the named controls plus anything still carrying a BACK action
const entries = slide.findAll(n =>
  /^Hit area · Back$|^Icon · chevron-left$/i.test(n.name) ||
  (n.reactions || []).some(r => (r.actions || []).some(a => a.type === 'BACK'))
);

for (const entry of entries) {
  const before = actionOn(entry);
  const beforeText = before
    ? before.type + (before.navigation ? ' ' + before.navigation + ' ' + (before.destinationId || '') : '')
    : 'no reaction';
  if (before && before.type === 'NODE' && before.destinationId === PREDECESSOR && before.navigation === 'NAVIGATE') {
    out.alreadyCorrect.push(entry.name + ' already -> DARK_03');
    continue;
  }
  if (APPLY) {
    try { entry.reactions = [JSON.parse(JSON.stringify(reaction))]; }
    catch (e) { out.problems.push(entry.name + ' reaction rejected: ' + e.message); continue; }
  }
  out.changed.push(entry.name + ' ' + beforeText + ' -> NAVIGATE DARK_03');
}

// 44x44 target around the chevron, centred on the header row
const chevron = slide.findOne(n => /^Icon · chevron-left$/i.test(n.name));
let hit = slide.findOne(n => /^Hit area · Back$/i.test(n.name));
if (!chevron) {
  out.problems.push('no chevron on slide 3');
} else {
  const cb = chevron.absoluteBoundingBox;
  const centre = { x: cb.x + cb.width / 2 - sb.x, y: cb.y + cb.height / 2 - sb.y };
  if (!hit && APPLY) {
    hit = figma.createRectangle();
    hit.name = 'Hit area · Back';
    hit.fills = [{ type: 'SOLID', color: { r: 1, g: 1, b: 1 }, opacity: 0.01 }];
    slide.appendChild(hit);
    slide.insertChild(0, hit);
    out.geometry.push('created a 44x44 hit area around the chevron');
  }
  if (hit) {
    const needW = Math.max(44, Math.round(hit.width));
    const needH = Math.max(44, Math.round(hit.height));
    const wantX = Math.round(centre.x - needW / 2);
    const wantY = Math.round(HEADER_CENTRE_Y - needH / 2);
    if (hit.width < 44 || hit.height < 44) {
      out.geometry.push('target was ' + Math.round(hit.width) + 'x' + Math.round(hit.height) + ', grown to 44x44');
    }
    if (APPLY) {
      if (hit.width !== needW || hit.height !== needH) hit.resize(needW, needH);
      hit.x = wantX; hit.y = wantY;
    }
    const hb = hit.absoluteBoundingBox;
    if (hb.width < 44 || hb.height < 44) out.problems.push('hit area is still under 44x44');
    const inside = cb.x >= hb.x && cb.y >= hb.y &&
      cb.x + cb.width <= hb.x + hb.width && cb.y + cb.height <= hb.y + hb.height;
    const pos = rel(hit), cpos = rel(chevron);
    out.geometry.push('target ' + Math.round(hb.width) + 'x' + Math.round(hb.height) + ' at ' + pos[0] + ',' + pos[1] +
      '; chevron ' + Math.round(cb.width) + 'x' + Math.round(cb.height) + ' at ' + cpos[0] + ',' + cpos[1] +
      '; ' + (inside ? 'covered' : 'NOT COVERED'));
    if (!inside) out.problems.push('the chevron is not inside its 44x44 target');
    const a = actionOn(hit);
    if (!(a && a.type === 'NODE' && a.destinationId === PREDECESSOR && a.navigation === 'NAVIGATE')) {
      if (APPLY) {
        try { hit.reactions = [JSON.parse(JSON.stringify(reaction))]; }
        catch (e) { out.problems.push('hit area reaction rejected: ' + e.message); }
      }
      out.changed.push('Hit area · Back wired after the geometry pass');
    }
    if (!(a && a.destinationId === PREDECESSOR)) {
      const after = actionOn(hit);
      if (!(after && after.destinationId === PREDECESSOR)) out.problems.push('hit area does not point at DARK_03');
    }
  }
}

// read the result back, so the report is evidence rather than the script's intention
for (const entry of slide.findAll(n => (n.reactions || []).length)) {
  const a = actionOn(entry);
  if (!a) continue;
  const dest = a.destinationId ? await figma.getNodeByIdAsync(a.destinationId) : null;
  out.verified.push(entry.name + ' -> ' + (a.type === 'BACK' ? 'BACK (history)' :
    (dest ? dest.name.replace(/^DARK_/, '').slice(0, 24) : 'MISSING ' + a.destinationId)) +
    (a.transition ? ' ' + a.transition.type + ' ' + (a.transition.direction || '') + ' ' + Math.round((a.transition.duration || 0) * 1000) + ' ms' : ''));
  if (a.type === 'BACK') out.problems.push(entry.name + ' still uses a history pop');
}

return out;

