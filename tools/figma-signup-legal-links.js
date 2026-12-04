// figma-signup-legal-links.js - make the consent links real on "Create your account", make Back dynamic,
// and verify Log in. Read the comment first: three of the four findings were only visible in the file.
//
//   node tools/figma-cli.js script uzTHnydXGeZSmImS5k2cLv tools/figma-signup-legal-links.js "signup legal links"
//
// Measured on 14 Nov 2026, before the fix, on DARK_05_SignUp_Email (85:2):
//
// 1. DEAD CONSENT LINKS. `Consent label` (1488:80) reads "I agree to the Terms and Privacy Policy." and
//    already styles both phrases as underlined blue ranges, but the sentence is ONE text node with no
//    reaction and no hit area. A Figma reaction attaches to a node, never to a character range, so the
//    honest fix keeps the sentence exactly as drawn and lays a transparent 44 pt target over each range,
//    measured from the node's own font, size and letter spacing. Targets are named
//    "Hit area · Terms" / "Hit area · Privacy Policy".
//
// 2. NO LEGAL DOCUMENTS. The file contains no Terms of Service and no Privacy Policy frame anywhere, so
//    a link had nowhere to go. The two sheets are created here from DARK_184's AI-disclaimer sheet
//    (946:2) - the file's own sheet pattern: 390x844, scrim, grabber, title, body, one 50 pt Close
//    button. They are opened as OVERLAYS (the pattern 1573:77 already uses for the Add-course sheet) and
//    closed with the CLOSE action, so dismissing a sheet does not leave an entry in the navigation
//    history for the dynamic Back arrow to pop into. Every exit (scrim, button, label) is CLOSE.
//    Copy is labelled "Summary for this prototype", not presented as reviewed legal text: docs/20 flags
//    the legal line as awaiting legal review.
//
// 3. FIXED BACK ARROW. The 44x44 "Back hit area" (8,52) and the chevron inside it are wired to a fixed
//    NAVIGATE -> 84:69. That is right only when the reader came through onboarding. "Create account" on
//    DARK_07 (Login) also lands on 85:2, and a fixed arrow sends that reader forward into slide 3. Both
//    become BACK, the history pop the audit already uses on DARK_04 and DARK_41.
//
// 4. FRAME-LEVEL TAP TRAP. The frame itself carried ON_CLICK -> 85:27, so a tap anywhere the fields do
//    not cover - the gaps around the consent sentence, the checkbox - jumped to verification. Same
//    defect the onboarding slides had (docs/20 section 8.1). Removed; the CTA keeps its own reaction.
//
// Already correct, verified rather than touched: "Log in" - text 1488:83 AND a 342x44 hit area at
// (24,780) both go to 85:44 with Push left.
//
// Idempotent: existing legal sheets and hit areas are re-checked and re-pointed, never duplicated.
const APPLY = true;

const PAGE = '83:2';                    // 6 · Screens (dark, default)
const SIGNUP = '85:2';                  // DARK_05_SignUp_Email
const SHEET_DONOR = '946:2';            // DARK_184_AI_Disclaimer_Sheet
const OVERLAY_DONOR = '1573:77';        // "Add course chip" - ON_CLICK -> OVERLAY
const CLOSE_DONOR = '1663:398';         // Scrim in the Add-course sheet - ON_CLICK -> CLOSE
const BACK_DONOR = '1130:36';           // "Back hit area" on DARK_41 - ON_CLICK -> BACK
const LOGIN = '85:44';                  // DARK_07_Login

const TEXT_PRIMARY = { r: 0.945, g: 0.961, b: 0.976 };
const TEXT_SECONDARY = { r: 0.796, g: 0.835, b: 0.882 };

// The two sheets live in the same row as DARK_186/187 (the other sheets), which is empty from x 7210.
const SHEETS = [
  {
    key: 'terms',
    name: 'DARK_189_Terms_Sheet_Saleh_202300540',
    x: 7210, y: 5660,
    title: 'Terms of Service',
    body: [
      'Summary for this prototype \u00b7 14 November 2026',
      '',
      'Using StudyForge',
      'StudyForge is a study aid. AI summaries, cards and quizzes can be wrong, so check them against your course material before relying on them.',
      '',
      'Your material',
      'You keep ownership of what you upload. You give us permission to process it to generate study aids for your account.',
      '',
      'Your account',
      'Keep your password to yourself; you are responsible for activity on your account. Accounts may be suspended for abuse, including uploading someone else\'s work without permission.',
      '',
      'Plans and payments',
      'Paid plans renew each month until cancelled in Settings. Exam Boost is a one-off purchase for one exam period.',
      '',
      'Ending use',
      'Delete your account at any time in Settings. We may end access if these terms are broken.'
    ],
    headings: ['Using StudyForge', 'Your material', 'Your account', 'Plans and payments', 'Ending use']
  },
  {
    key: 'privacy',
    name: 'DARK_190_Privacy_Sheet_Saleh_202300540',
    x: 7640, y: 5660,
    title: 'Privacy Policy',
    body: [
      'Summary for this prototype \u00b7 14 November 2026',
      '',
      'What we collect',
      'Your account details, the material you upload, and how you use your study plan.',
      '',
      'Where it is processed',
      'On-device AI never sends your material off the phone. Cloud AI is opt-in per document and sends only the pages you choose.',
      '',
      'What we never do',
      'We do not sell your data and we do not use your material for advertising.',
      '',
      'Who can see it',
      'Only you, and the tutor or group members you choose to share a space with. Admins see moderation reports, not your library.',
      '',
      'Keeping and deleting',
      'Your material is kept while your account is open. Delete your account and it is removed within 30 days.',
      '',
      'Questions',
      'Ask in Settings \u203a Help.'
    ],
    headings: ['What we collect', 'Where it is processed', 'What we never do', 'Who can see it', 'Keeping and deleting', 'Questions']
  }
];

const out = {
  sheetsCreated: [], sheetsReused: [], sheets: [],
  linksWired: [], backWired: [], trapsRemoved: [],
  verified: [], alreadyClean: [], problems: []
};

const page = await figma.getNodeByIdAsync(PAGE);
await figma.setCurrentPageAsync(page);
const signup = await figma.getNodeByIdAsync(SIGNUP);
if (!signup) return { error: 'DARK_05 not found at ' + SIGNUP };
const section = signup.parent;
const sb = signup.absoluteBoundingBox;

await figma.loadFontAsync({ family: 'Inter', style: 'Regular' });
await figma.loadFontAsync({ family: 'Inter', style: 'Semi Bold' });

const cloneReaction = node => JSON.parse(JSON.stringify(node.reactions[0]));
const overlayReaction = cloneReaction(await figma.getNodeByIdAsync(OVERLAY_DONOR));
const closeReaction = cloneReaction(await figma.getNodeByIdAsync(CLOSE_DONOR));
const backReaction = cloneReaction(await figma.getNodeByIdAsync(BACK_DONOR));

// MARK: Sheets

async function ensureSheet(cfg) {
  const existing = section.children.find(n => n.type === 'FRAME' && n.name === cfg.name);
  let frame = existing;
  if (existing) {
    out.sheetsReused.push(cfg.name);
  } else {
    const donor = await figma.getNodeByIdAsync(SHEET_DONOR);
    if (!donor) { out.problems.push('donor sheet ' + SHEET_DONOR + ' missing'); return null; }
    frame = donor.clone();
    section.appendChild(frame);
    frame.name = cfg.name;
    out.sheetsCreated.push(cfg.name);
  }

  // position in the section's coordinate space (SECTION children are offset by the section origin)
  const secBox = section.absoluteBoundingBox;
  frame.x = cfg.x - secBox.x;
  frame.y = cfg.y - secBox.y;
  frame.resize(390, 844);
  frame.clipsContent = true;

  const sheet = frame.findOne(n => n.name === 'Sheet');
  const grabber = frame.findOne(n => n.name === 'Grabber');
  const title = frame.findOne(n => n.name === 'Sheet title');
  const cta = frame.findOne(n => n.name === 'Primary CTA');
  const ctaLabel = frame.findOne(n => n.name === 'Primary label');
  const scrim = frame.findOne(n => n.name === 'Scrim');
  if (!sheet || !grabber || !title || !cta || !ctaLabel || !scrim) {
    out.problems.push(cfg.name + ' is missing one of Sheet/Grabber/title/CTA/label/Scrim');
    return frame;
  }

  // the sheet runs from y 112 to the bottom edge; 24 pt top corners as the donor had
  sheet.y = 112; sheet.resize(390, 732); sheet.cornerRadius = 24;
  grabber.y = 122;
  title.y = 146;
  await figma.loadFontAsync(title.fontName);
  title.characters = cfg.title;
  title.textAutoResize = 'WIDTH_AND_HEIGHT';

  // the donor carries a Note, a Rule and three bullets; a legal sheet needs prose, not a bullet list
  for (const n of frame.children.filter(c => /^(Note|Rule|Bullet|Bullet text)$/.test(c.name))) n.remove();

  const bodyText = cfg.body.join('\n');
  // a second run re-uses the body it wrote the first time instead of stacking a duplicate
  let body = frame.findOne(n => n.name === 'Body');
  if (!body) {
    body = figma.createText();
    body.name = 'Body';
    frame.appendChild(body);
  }
  body.textAutoResize = 'NONE';
  body.x = 28; body.y = 190;
  body.fontName = { family: 'Inter', style: 'Regular' };
  body.fontSize = 14;
  body.lineHeight = { unit: 'PIXELS', value: 20 };
  body.textAlignHorizontal = 'LEFT';
  body.fills = [{ type: 'SOLID', color: TEXT_SECONDARY }];
  body.resize(334, 20);
  body.characters = bodyText;
  body.textAutoResize = 'HEIGHT';

  for (const heading of cfg.headings) {
    const start = bodyText.indexOf(heading);
    if (start < 0) { out.problems.push(cfg.name + ' missing heading ' + heading); continue; }
    const end = start + heading.length;
    body.setRangeFontName(start, end, { family: 'Inter', style: 'Semi Bold' });
    body.setRangeFills(start, end, [{ type: 'SOLID', color: TEXT_PRIMARY }]);
  }

  cta.y = 752;
  cta.resize(334, 50);
  ctaLabel.y = 766;
  await figma.loadFontAsync(ctaLabel.fontName);
  ctaLabel.characters = 'Close';

  if (body.y + body.height > cta.y - 8) {
    out.problems.push(cfg.name + ' body ' + Math.round(body.height) + ' pt overruns the Close button');
  }

  // every exit closes the overlay; the donor's NAVIGATE would have made a second history entry
  for (const n of [scrim, cta, ctaLabel]) {
    try { n.reactions = [JSON.parse(JSON.stringify(closeReaction))]; }
    catch (e) { out.problems.push(cfg.name + ' ' + n.name + ' CLOSE rejected: ' + e.message); }
  }

  out.sheets.push({
    name: frame.name, id: frame.id,
    abs: [Math.round(frame.absoluteBoundingBox.x), Math.round(frame.absoluteBoundingBox.y)],
    title: title.characters,
    bodyHeight: Math.round(body.height),
    roomLeft: Math.round(cta.y - 8 - (body.y + body.height)),
    exits: [scrim, cta, ctaLabel].map(n => n.name + '=' + ((n.reactions[0] || {}).actions || []).map(a => a.type).join('+'))
  });
  return frame;
}



// MARK: 1. the two legal sheets (created only if the file does not already have them)

const sheetFrames = {};
for (const cfg of SHEETS) {
  const frame = APPLY ? await ensureSheet(cfg) : section.children.find(n => n.type === 'FRAME' && n.name === cfg.name);
  if (frame) sheetFrames[cfg.key] = frame;
  else out.sheets.push({ name: cfg.name, WOULD: 'create at ' + cfg.x + ',' + cfg.y });
}
for (const cfg of SHEETS) {
  if (!sheetFrames[cfg.key]) out.problems.push('sheet ' + cfg.name + ' is not available, the ' + cfg.key + ' link cannot be wired');
}

// MARK: 2. consent link targets

const legal = signup.findOne(n => n.name === 'Consent label')
  || signup.findAll(n => n.type === 'TEXT' && /^I agree to the /.test(n.characters))[0];
if (!legal) return { error: 'consent label not found on DARK_05', out };

const rb = legal.absoluteRenderBounds;
if (!rb || rb.height > 24) {
  out.problems.push('consent label is not a single rendered line (' + (rb ? Math.round(rb.height) : 0) + ' pt tall)');
}
const textLeft = rb.x - sb.x;
const centreY = (rb.y - sb.y) + rb.height / 2;
const hitY = Math.round(centreY - 22);

// measure with the node's own type settings so the boxes follow the sentence even if it is edited
const measure = text => {
  const probe = figma.createText();
  probe.fontName = legal.fontName;
  probe.fontSize = legal.fontSize;
  probe.letterSpacing = legal.letterSpacing;
  probe.textCase = legal.textCase;
  probe.characters = text;
  probe.textAutoResize = 'WIDTH_AND_HEIGHT';
  const w = probe.width;
  probe.remove();
  return w;
};

const PREFIX = 'I agree to the ';
const JOINER = ' and ';
const TARGETS = [
  { word: 'Terms', sheet: 'terms', x: textLeft + measure(PREFIX) },
  { word: 'Privacy Policy', sheet: 'privacy', x: textLeft + measure(PREFIX) + measure('Terms') + measure(JOINER) }
];

const backHitArea = signup.findOne(n => /^Back hit area$/i.test(n.name));
const hitFill = backHitArea ? JSON.parse(JSON.stringify(backHitArea.fills)) : [];

for (const t of TARGETS) {
  const frame = sheetFrames[t.sheet];
  if (!frame) continue;
  const wordW = measure(t.word);
  const w = Math.max(44, Math.round(wordW + 12));
  const x = Math.round(t.x + wordW / 2 - w / 2);
  const name = 'Hit area \u00b7 ' + t.word;

  let hit = signup.findOne(n => n.name === name);
  if (!hit && !APPLY) {
    out.linksWired.push(t.word + ' WOULD add ' + w + 'x44 at ' + x + ',' + hitY + ' -> ' + frame.name);
    continue;
  }
  if (!hit) {
    hit = figma.createRectangle();
    hit.name = name;
    hit.fills = hitFill;
    signup.appendChild(hit);
    out.linksWired.push(t.word + ' added ' + w + 'x44 at ' + x + ',' + hitY);
  } else {
    out.linksWired.push(t.word + ' re-used existing ' + name);
  }
  hit.resize(w, 44);
  hit.x = x; hit.y = hitY;
  // above the sentence, so a tap on the word lands on the target rather than the text
  signup.insertChild(signup.children.indexOf(legal) + 1, hit);

  if (APPLY) {
    const reaction = JSON.parse(JSON.stringify(overlayReaction));
    for (const a of reaction.actions || []) a.destinationId = frame.id;
    if (reaction.action) reaction.action.destinationId = frame.id;
    if (reaction.trigger) reaction.trigger.type = 'ON_CLICK';
    try {
      hit.reactions = [reaction];
    } catch (e) {
      out.problems.push(name + ' OVERLAY reaction rejected: ' + e.message);
    }
  }
}

// styling is already there; report it so "underline or a bigger target" is answered in the record
const deco = legal.getStyledTextSegments(['textDecoration']).filter(g => g.textDecoration === 'UNDERLINE');
out.verified.push('consent ranges underlined: ' + deco.map(g => '"' + g.characters + '"').join(', '));

// MARK: 3. back arrow: 44x44 target, history-aware

for (const c of signup.findAll(n => /^Back hit area$|^Icon \u00b7 chevron-left$/i.test(n.name))) {
  const a0 = ((c.reactions[0] || {}).actions || [])[0];
  if (a0 && a0.type === 'BACK') {
    out.alreadyClean.push(c.name + ' already BACK');
    continue;
  }
  const before = a0 ? (a0.type + ' ' + (a0.navigation || '') + ' ' + (a0.destinationId || '')).trim() : 'no reaction';
  if (APPLY) {
    try { c.reactions = [JSON.parse(JSON.stringify(backReaction))]; }
    catch (e) { out.problems.push(c.name + ' BACK rejected: ' + e.message); continue; }
  }
  out.backWired.push(c.name + ' -> BACK (was ' + before + ')');
}

// if the file ever ships this control under 44, grow it around the chevron rather than leave it small
const chevron = signup.findOne(n => /^Icon \u00b7 chevron-left$/i.test(n.name));
if (backHitArea && chevron && (backHitArea.width < 44 || backHitArea.height < 44)) {
  const cb = chevron.absoluteBoundingBox;
  if (APPLY) {
    backHitArea.resize(Math.max(44, backHitArea.width), Math.max(44, backHitArea.height));
    backHitArea.x = Math.round(cb.x - sb.x + cb.width / 2 - backHitArea.width / 2);
    backHitArea.y = Math.round(cb.y - sb.y + cb.height / 2 - backHitArea.height / 2);
  }
  out.backWired.push('back target grown to ' + Math.round(backHitArea.width) + 'x' + Math.round(backHitArea.height) + ' around the chevron');
}

// MARK: 4. the frame-level trap

const frameReactions = signup.reactions || [];
const traps = frameReactions.filter(r => (r.trigger || {}).type === 'ON_CLICK');
if (traps.length) {
  if (APPLY) signup.reactions = frameReactions.filter(r => (r.trigger || {}).type !== 'ON_CLICK');
  out.trapsRemoved = traps.map(t => (t.actions || [])
    .map(a => a.type + ' ' + (a.navigation || '') + ' ' + (a.destinationId || '')).join(', '));
} else {
  out.alreadyClean.push('frame carries no ON_CLICK trap');
}

// MARK: 5. Log in: verified, not changed

for (const n of signup.findAll(n => /^Hit area \u00b7 Log in$|^Log in link$/.test(n.name))) {
  const a = ((n.reactions[0] || {}).actions || [])[0];
  if (!a || a.type !== 'NODE' || a.destinationId !== LOGIN) {
    out.problems.push(n.name + ' goes to ' + (a ? a.type + ' ' + (a.destinationId || '') : 'nothing') + ', expected ' + LOGIN);
    continue;
  }
  const dest = await figma.getNodeByIdAsync(LOGIN);
  out.verified.push(n.name + ' -> ' + (dest ? dest.name : LOGIN) + ' ' + Math.round(n.width) + 'x' + Math.round(n.height));
}

// MARK: 6. verification, read back from the file

const checkDest = async id => {
  try { return await figma.getNodeByIdAsync(id); } catch (e) { return null; }
};

for (const t of TARGETS) {
  const hit = signup.findOne(n => n.name === 'Hit area \u00b7 ' + t.word);
  if (!hit) { out.problems.push('no hit area for ' + t.word); continue; }
  const a = ((hit.reactions[0] || {}).actions || [])[0];
  if (!a) { out.problems.push(t.word + ' target has no reaction'); continue; }
  const dest = await checkDest(a.destinationId);
  if (!dest) { out.problems.push(t.word + ' destination does not resolve: ' + a.destinationId); continue; }
  out.verified.push(t.word + ' target ' + Math.round(hit.width) + 'x' + Math.round(hit.height) +
    ' at ' + Math.round(hit.x) + ',' + Math.round(hit.y) + ' -> ' + dest.name.slice(0, 28) +
    ' (' + a.navigation + ', ' + (dest.children || []).filter(c => (c.reactions || []).length).length + ' wired exits in the sheet)');
}

const backAfter = signup.findAll(n => /^Back hit area$|^Icon \u00b7 chevron-left$/i.test(n.name))
  .map(n => n.name + '=' + (((n.reactions[0] || {}).actions || [])[0] || {}).type);
out.verified.push('back controls after: ' + backAfter.join(', '));
out.verified.push('frame ON_CLICK after: ' + (signup.reactions || []).filter(r => (r.trigger || {}).type === 'ON_CLICK').length);

for (const cfg of SHEETS) {
  const frame = sheetFrames[cfg.key];
  if (!frame) continue;
  const closeCount = frame.findAll(n => (n.reactions || []).some(r => (r.actions || []).some(a => a.type === 'CLOSE'))).length;
  if (closeCount < 3) out.problems.push(frame.name + ' has only ' + closeCount + ' CLOSE exits');
  const titleNode = frame.findOne(n => n.name === 'Sheet title');
  if (!titleNode || titleNode.characters !== cfg.title) out.problems.push(frame.name + ' title is "' + (titleNode && titleNode.characters) + '"');
}

return out;

