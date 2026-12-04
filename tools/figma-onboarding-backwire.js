// figma-onboarding-backwire.js - clear the onboarding click trap, then give 03 and 04 a working back arrow.
//
//   node tools/figma-cli.js script uzTHnydXGeZSmImS5k2cLv tools/figma-onboarding-backwire.js "onboarding back wiring"
//
// Three findings, all read from the file rather than from a screenshot:
//
// 1. CLICK TRAP. DARK_02/03/04 (84:24, 84:42, 84:69) each carry an ON_CLICK reaction on the FRAME ITSELF,
//    not on a child, so a tap anywhere the artwork does not cover advances a slide. That is why reading a
//    step or inspecting the UI jumps the prototype forward. The child buttons are already wired, so the
//    frame-level reaction is pure noise and is removed. The splash keeps its ON_CLICK: tapping a launch
//    splash to skip the 2 s animation is intended and is recorded as such in the audit.
//
// 2. DEAD BACK ARROW. 84:42 and 84:69 carry "Icon · chevron-left" with no reaction and no hit area, so the
//    arrow renders and does nothing. The clone source is DARK_05_SignUp_Email (85:2), the screen that
//    follows onboarding: "Back hit area" 44x44 at 8,52 painted #0b1220 at 1 %, chevron 8x16 at 22,66, both
//    ON_CLICK -> PUSH RIGHT 0.3 s. This script keeps the onboarding chevron where it is drawn and drops a
//    44x44 "Hit area · Back" centred on it, with the reaction on the hit area AND on the icon (the file's
//    rule in section 8.1 of the audit).
//
//    Destination: 03 -> 02 is a fixed NAVIGATE, because 03 is only ever entered from 02. 04 gets a
//    history-aware BACK instead, because it is entered both from 03 and from the sign-up screen's back
//    arrow (85:2 -> 84:69); a fixed link would send a sign-up returner forward into slide 3. This is the
//    same reasoning the audit records for DARK_128's inbox back arrow.
//
//    SUPERSEDED FOR 04 ON 14 NOV 2026 - kept as the record of why it was written this way. 85:2's own back
//    arrow is now dynamic, so nothing enters 84:69 from the account screen any more, and the history pop
//    was inert when slide 3 was presented directly. 84:69 -> 84:42 is now a fixed link with the same
//    transition as DARK_03's; see tools/figma-onboarding-slide3-back.js.
//
// 3. HEADER BASELINE. In one 44 pt row, Skip's hit area sits at y 50 (centre 72) while its label's box
//    centre is 70.5 and the chevron's is 68 - the arrow reads 4 px high. Everything in the row is centred
//    on 72: chevron 56 -> 60 (24 pt glyph), label 61 -> 62 (19 pt box, centre 71.5), hit areas unchanged.
//
// Idempotent: a screen that already has a wired back control is reported, not duplicated, and a frame with
// no ON_CLICK is reported as already clean.
const APPLY = true;
const HEADER_CENTRE = 72;                // the 44 pt header row runs y 50..94, so its centre is 72
const CFG = [
  { id: '84:24', slide: '02', dest: '84:42', mode: 'NAVIGATE', back: false },  // no back arrow on slide 2
  { id: '84:42', slide: '03', dest: '84:24', mode: 'NAVIGATE', back: true },
  { id: '84:69', slide: '04', dest: null, mode: 'BACK', back: true }
];
const DONOR = '85:2';                    // DARK_05_SignUp_Email, the screen after onboarding

const out = { trapsRemoved: [], aligned: [], backWired: [], verified: [], skipped: [], problems: [] };
const page = await figma.getNodeByIdAsync('83:2');
await figma.setCurrentPageAsync(page);

// one donor reaction + paint, cloned so the new control cannot drift from the auth flow's own back arrows
const donorFrame = await figma.getNodeByIdAsync(DONOR);
const donor = donorFrame.findOne(n => n.name === 'Back hit area');
if (!donor || !(donor.reactions || []).length) return 'ABORT: donor ' + DONOR + ' has no wired back hit area';
const donorReaction = JSON.parse(JSON.stringify(donor.reactions[0]));
const donorFill = JSON.parse(JSON.stringify(donor.fills));

for (const cfg of CFG) {
  const s = await figma.getNodeByIdAsync(cfg.id);
  if (!s) { out.problems.push(cfg.id + ' not found'); continue; }

  // 1. the frame-level click trap
  const own = s.reactions || [];
  const traps = own.filter(r => r.trigger.type === 'ON_CLICK');
  if (!traps.length) out.skipped.push(cfg.slide + ' has no frame-level ON_CLICK');
  else if (APPLY) {
    try {
      s.reactions = own.filter(r => r.trigger.type !== 'ON_CLICK');
      out.trapsRemoved.push(cfg.slide + ' removed ' + traps.length + ' frame-level ON_CLICK -> ' +
        traps.map(r => r.actions.map(a => a.destinationId || a.type).join(',')).join('; ') +
        ', kept ' + (own.length - traps.length) + ' other reaction(s)');
    } catch (e) { out.problems.push(cfg.slide + ' could not clear frame reaction: ' + e.message); }
  }

  // 2. header baseline: every control in the 44 pt header row is centred on HEADER_CENTRE
  let chevron = null, cb = null;
  const sb = s.absoluteBoundingBox;
  if (cfg.back) {
    chevron = s.findOne(n => n.name === 'Icon · chevron-left');
    if (!chevron) { out.problems.push(cfg.slide + ' has no "Icon · chevron-left"'); continue; }
    cb = chevron.absoluteBoundingBox;
    const chevCentre = (cb.y - sb.y) + cb.height / 2;
    const wantY = HEADER_CENTRE - cb.height / 2;
    const relY = Math.round(cb.y - sb.y);
    if (Math.abs(chevCentre - HEADER_CENTRE) > 0.25) {
      if (APPLY) chevron.y = chevron.y + (wantY - relY);
      out.aligned.push(cfg.slide + ' chevron ' + relY + '..' + Math.round(relY + cb.height) + ' (centre ' +
        Math.round(chevCentre) + ') -> y ' + wantY + ' (centre ' + HEADER_CENTRE + ')');
    } else {
      out.skipped.push(cfg.slide + ' chevron already on the row centre');
    }
  }
  for (const t of s.findAll(n => n.type === 'TEXT' && n.characters.trim() === 'Skip')) {
    const centre = t.y + t.height / 2;
    if (Math.abs(centre - HEADER_CENTRE) <= 0.25) { out.skipped.push(cfg.slide + ' Skip label already on the row centre'); continue; }
    const want = HEADER_CENTRE - t.height / 2;        // half pixels are legal and keep the centre exact
    const before = t.y;
    if (APPLY) t.y = want;
    out.aligned.push(cfg.slide + ' Skip label ' + before + ' -> ' + want + ' (box centre ' +
      (want + t.height / 2) + ', row ' + HEADER_CENTRE + ')');
  }
  if (!cfg.back) {
    out.verified.push(cfg.slide + ' frame ON_CLICK remaining=' +
      (s.reactions || []).filter(r => r.trigger.type === 'ON_CLICK').length + ' (slide has no back arrow)');
    continue;
  }
  // 3. the back control
  const existing = s.findAll(n => /^hit area · back$|^back hit area$/i.test(n.name));
  if (existing.length) {
    const wired = existing.filter(n => (n.reactions || []).length);
    out.skipped.push(cfg.slide + ' already has ' + existing.length + ' back hit area(s), ' + wired.length + ' wired');
    if (!(chevron.reactions || []).length && wired.length) {
      try {
        chevron.reactions = [JSON.parse(JSON.stringify(wired[0].reactions[0]))];
        out.backWired.push(cfg.slide + ' icon reaction copied from its existing hit area');
      } catch (e) { out.problems.push(cfg.slide + ' icon reaction rejected: ' + e.message); }
    }
  } else {
    const reaction = JSON.parse(JSON.stringify(donorReaction));
    if (cfg.mode === 'BACK') {
      // a history pop is its own action type: { type: 'BACK' }, no destination and no transition
      reaction.actions = [{ type: 'BACK' }];
      reaction.action = { type: 'BACK' };
    } else {
      for (const a of (reaction.actions || [])) { a.destinationId = cfg.dest; a.navigation = 'NAVIGATE'; }
      if (reaction.action) { reaction.action.destinationId = cfg.dest; reaction.action.navigation = 'NAVIGATE'; }
    }

    const hitW = 44, hitH = 44;
    const hitX = Math.round((cb.x - sb.x) + cb.width / 2 - hitW / 2);
    const hitY = Math.round(HEADER_CENTRE - hitH / 2);

    if (!APPLY) {
      out.backWired.push(cfg.slide + ' WOULD add 44x44 hit area at ' + hitX + ',' + hitY + ' -> ' + (cfg.dest || 'BACK'));
      continue;
    }

    const hit = figma.createRectangle();
    hit.name = 'Hit area · Back';
    hit.fills = donorFill;
    s.appendChild(hit);
    hit.resize(hitW, hitH);
    hit.x = hitX; hit.y = hitY;
    try {
      hit.reactions = [JSON.parse(JSON.stringify(reaction))];
      chevron.reactions = [JSON.parse(JSON.stringify(reaction))];
    } catch (e) {
      hit.remove();
      out.problems.push(cfg.slide + ' reaction rejected: ' + e.message);
      continue;
    }
    s.insertChild(0, hit);
    const tr = reaction.actions[0].transition;
    out.backWired.push(cfg.slide + ' hit area ' + hitW + 'x' + hitH + ' at ' + hitX + ',' + hitY +
      ' + icon -> ' + (cfg.dest || 'BACK (history)') + ' ' + (tr ? tr.type + ' ' + (tr.direction || '') : ''));
  }

  // 4. verification: every back entry point resolves, and the glyph sits inside its target
  const hb = s.findAll(n => /^hit area · back$|^back hit area$/i.test(n.name));
  for (const h of hb) {
    const r = (h.reactions || [])[0];
    const a = r && r.actions && r.actions[0];
    if (!r) { out.problems.push(cfg.slide + ' back hit area has no reaction'); continue; }
    if (a.type === 'BACK' || a.navigation === 'BACK') { out.verified.push(cfg.slide + ' back hit area -> BACK (history)'); continue; }
    let dest = null;
    try { dest = a.destinationId ? await figma.getNodeByIdAsync(a.destinationId) : null; } catch (e) { dest = null; }
    if (!dest) { out.problems.push(cfg.slide + ' back destination does not resolve: ' + a.destinationId); continue; }
    let p = dest; while (p && p.type !== 'PAGE') p = p.parent;
    out.verified.push(cfg.slide + ' back -> ' + dest.name.slice(0, 24) + ' (' + (p && p.id === page.id ? 'same page' : 'CROSS-PAGE') + ')');
  }
  const gb = chevron.absoluteBoundingBox, hbb = hb[0] && hb[0].absoluteBoundingBox;
  if (hbb && gb) {
    const inside = gb.x >= hbb.x && gb.y >= hbb.y && gb.x + gb.width <= hbb.x + hbb.width && gb.y + gb.height <= hbb.y + hbb.height;
    out.verified.push(cfg.slide + ' glyph ' + (inside ? 'inside' : 'OUTSIDE') + ' its 44x44 target');
    if (!inside) out.problems.push(cfg.slide + ' chevron is not covered by the back hit area');
  }
  out.verified.push(cfg.slide + ' icon reaction=' + (chevron.reactions || []).length +
    ', frame ON_CLICK remaining=' + (s.reactions || []).filter(r => r.trigger.type === 'ON_CLICK').length);
}
return out;


