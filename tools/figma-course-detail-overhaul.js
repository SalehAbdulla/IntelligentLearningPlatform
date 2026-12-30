// figma-course-detail-overhaul.js - DARK_25 Course Detail: remove the opaque blue header slab and
// re-dress the screen in the dark language the rest of the file uses.
//
//   node tools/figma-cli.js script uzTHnydXGeZSmImS5k2cLv tools/figma-course-detail-overhaul.js "course detail overhaul"
//
// MEASURED BEFORE (85:439 DARK_25_Course_Detail_Saleh_202300540):
//   RECTANGLE "Rectangle" 0,0 390x190 fill #0071e3 at 100 %  <- the only opaque layer on the screen; it
//       covers the top 190 pt, hides the three 24 %-alpha glows that every other dark screen shows, and
//       forces the title, the subtitle and all five tabs onto #0b1220 dark ink.
//   title 28 Bold #0b1220 · subtitle 15 #0b1220 · tabs 13 #0b1220 · active underline 56x3 #ffffff at 22 %
//   FAB 300,676 60x60 — 108 pt above the bottom edge, and unwired (no reaction on the pill or the plus)
//   status bar: absent (every sibling screen carries "9:41" 28,16 and a "Status icons" frame at 300,21)
//
// WHAT THIS DOES, in the file's own tokens rather than the review's guesses:
//   1. deletes the opaque slab, leaving the frame's gradient (#0b1220 -> #10233a) and the 24 % glows;
//   2. title -> #f1f5f9 (textPrimary dark) and subtitle -> #cbd5e1 (textSecondary), the pair DARK_116 and
//      DARK_112 already use for their headers at y 84/132;
//   3. tabs -> #94a3b8 inactive / #f1f5f9 active, indicator 56x3 -> #0a84ff at 100 %;
//   4. back target 26,52 -> 16,40 (44x44) with the 20 pt glyph at 28,52, so the target clears the 92 pt
//      title by 8 pt; its existing NAVIGATE to the courses list is kept;
//   5. clones the status bar from DARK_24 so the screen stops being the one dark screen without one;
//   6. FAB -> 306,726: 24 pt from the right edge and 24 pt above the 34 pt safe area, and wired to
//      DARK_26_MaterialUpload_SourcePicker (85:471) on both the pill and the plus;
//   7. DARK_24's "Data Structures" card is wired to this screen, because nothing linked to 85:439 at all -
//      the screen was unreachable in the prototype, which is why its FAB and its back were dead ends.
//
// Idempotent: every step checks the current state and reports "already" instead of repeating itself.
const SCREEN = '85:439';                 // DARK_25_Course_Detail
const COURSES = '85:394';                // DARK_24_Courses_List
const PICKER = '85:471';                 // DARK_26_MaterialUpload_SourcePicker
const DARK = { primary: '#f1f5f9', secondary: '#cbd5e1', tertiary: '#94a3b8', accent: '#0a84ff' };
const FAB = { size: 60, right: 24, aboveSafeArea: 24, safeBottom: 34, screen: 844, width: 390 };

const rgbOf = h => ({ r: parseInt(h.slice(1, 3), 16) / 255, g: parseInt(h.slice(3, 5), 16) / 255, b: parseInt(h.slice(5, 7), 16) / 255 });
const hexOf = c => '#' + [c.r, c.g, c.b].map(v => Math.round(v * 255).toString(16).padStart(2, '0')).join('');
const out = { removed: [], repainted: [], moved: [], wired: [], verified: [], skipped: [], problems: [] };

const page = await figma.getNodeByIdAsync('83:2');
await figma.setCurrentPageAsync(page);
const s = await figma.getNodeByIdAsync(SCREEN);
if (!s) return 'ABORT: ' + SCREEN + ' not found';
const sb = s.absoluteBoundingBox;

// the reaction shape the file uses for a forward push
const pushLeft = dest => ({
  trigger: { type: 'ON_CLICK' },
  action: { type: 'NODE', destinationId: dest, navigation: 'NAVIGATE', transition: { type: 'PUSH', direction: 'LEFT', matchLayers: false, easing: { type: 'EASE_IN_AND_OUT' }, duration: 0.3 }, resetVideoPosition: false },
  actions: [{ type: 'NODE', destinationId: dest, navigation: 'NAVIGATE', transition: { type: 'PUSH', direction: 'LEFT', matchLayers: false, easing: { type: 'EASE_IN_AND_OUT' }, duration: 0.3 }, resetVideoPosition: false }]
});
const paint = (n, hex) => { n.fills = [{ type: 'SOLID', color: rgbOf(hex), opacity: 1 }]; };

// 1. the opaque header slab
for (const n of s.children.slice()) {
  if (n.type !== 'RECTANGLE') continue;
  const b = n.absoluteBoundingBox;
  if (!b) continue;
  const f = (n.fills || []).find(x => x.type === 'SOLID' && x.color && x.visible !== false);
  if (!f || (f.opacity !== undefined && f.opacity < 0.9)) continue;
  const full = b.width >= sb.width - 2 && (b.x - sb.x) <= 2;
  if (!full || b.height < 120 || b.height > 260) continue;
  if ((n.reactions || []).length) { out.problems.push('header slab carries a reaction; left alone'); continue; }
  try { n.remove(); out.removed.push('opaque header ' + Math.round(b.width) + 'x' + Math.round(b.height) + ' ' + hexOf(f.color)); }
  catch (e) { out.problems.push('could not remove header slab: ' + e.message); }
}

// 2. title + subtitle ink
for (const t of s.findAll(n => n.type === 'TEXT')) {
  const txt = (t.characters || '').trim();
  if (/^Data Structures$/.test(txt)) {
    const cur = hexOf(t.fills[0].color);
    if (cur !== DARK.primary) { paint(t, DARK.primary); out.repainted.push('title ' + cur + ' -> ' + DARK.primary); }
    else out.skipped.push('title already ' + DARK.primary);
  } else if (/^CS201/.test(txt)) {
    const cur = hexOf(t.fills[0].color);
    if (cur !== DARK.secondary) { paint(t, DARK.secondary); out.repainted.push('subtitle ' + cur + ' -> ' + DARK.secondary); }
    else out.skipped.push('subtitle already ' + DARK.secondary);
  }
}

// 3. tabs + indicator
const TABS = ['Materials', 'Decks', 'Quizzes', 'Plans', 'Members'];
for (const t of s.findAll(n => n.type === 'TEXT' && TABS.indexOf((n.characters || '').trim()) >= 0)) {
  const active = t.characters.trim() === 'Materials';
  const want = active ? DARK.primary : DARK.tertiary;
  const cur = t.fills[0] && t.fills[0].color ? hexOf(t.fills[0].color) : 'none';
  if (cur !== want) { paint(t, want); out.repainted.push('tab "' + t.characters.trim() + '" ' + cur + ' -> ' + want); }
  if (active) { if (t.fontName.style !== 'Semi Bold') { try { t.fontName = { family: t.fontName.family, style: 'Semi Bold' }; } catch (e) { out.problems.push('tab weight: ' + e.message); } } }
}
for (const r of s.children.filter(n => n.type === 'RECTANGLE' && n.absoluteBoundingBox &&
  Math.round(n.absoluteBoundingBox.width) >= 40 && Math.round(n.absoluteBoundingBox.width) <= 70 &&
  Math.round(n.absoluteBoundingBox.height) <= 4)) {
  const b = r.absoluteBoundingBox;
  const cur = r.fills[0] && r.fills[0].color ? hexOf(r.fills[0].color) : 'none';
  const op = r.fills[0] ? r.fills[0].opacity : 1;
  if (cur !== DARK.accent || (op !== undefined && op < 1)) {
    paint(r, DARK.accent);
    out.repainted.push('tab indicator ' + cur + (op !== undefined ? '/op' + op : '') + ' -> ' + DARK.accent + ' at ' +
      Math.round(b.width) + 'x' + Math.round(b.height));
  } else out.skipped.push('tab indicator already ' + DARK.accent);
}

// 4. back control: 44x44 at 16,40, glyph 20x20 at 28,52 (8 pt clear of the 92 pt title)
const hit = s.findOne(n => n.name === 'Hit area · Back');
const glyph = s.findOne(n => n.name === 'Back');
if (hit && glyph) {
  const hb = hit.absoluteBoundingBox, gb = glyph.absoluteBoundingBox;
  if (Math.round(hb.x - sb.x) !== 16 || Math.round(hb.y - sb.y) !== 40) {
    hit.x += (sb.x + 16) - hb.x; hit.y += (sb.y + 40) - hb.y;
    out.moved.push('back target -> 16,40 (' + Math.round(hit.width) + 'x' + Math.round(hit.height) + ')');
  } else out.skipped.push('back target already 16,40');
  if (Math.round(gb.x - sb.x) !== 28 || Math.round(gb.y - sb.y) !== 52) {
    glyph.x += (sb.x + 28) - gb.x; glyph.y += (sb.y + 52) - gb.y;
    out.moved.push('back glyph -> 28,52');
  } else out.skipped.push('back glyph already 28,52');

  // the chevron was stroked #0b1220 (onAccent ink, readable on the old blue slab). On the dark canvas it
  // disappears, so it takes the #f1f5f9 stroke every sibling back arrow uses (DARK_112, DARK_116).
  for (const v of glyph.findAll(n => n.type === 'VECTOR')) {
    const strokes = Array.isArray(v.strokes) ? v.strokes : [];
    if (!strokes.length || !strokes[0].color) continue;
    const cur = hexOf(strokes[0].color);
    if (cur === DARK.primary) { out.skipped.push('back glyph already ' + DARK.primary); continue; }
    v.strokes = strokes.map(st => Object.assign({}, st, { color: rgbOf(DARK.primary) }));
    out.repainted.push('back glyph stroke ' + cur + ' -> ' + DARK.primary);
  }
  if (!(hit.reactions || []).length || !(glyph.reactions || []).length) out.problems.push('back control lost a reaction');

  // the 1 % white hit paint the file-wide sweep applied reads as a pale square once the blue slab is gone.
  // DARK_05's back target solves the same problem with 1 % of the dark ink instead, which stays hit-testable
  // and paints nothing perceptible on the canvas.
  const hf = (Array.isArray(hit.fills) ? hit.fills : [])[0];
  const hfx = hf && hf.color ? hexOf(hf.color) : 'none';
  if (hfx === '#ffffff') {
    hit.fills = [{ type: 'SOLID', color: rgbOf('#0b1220'), opacity: 0.01 }];
    out.repainted.push('back target paint #ffffff/1% -> #0b1220/1% (no pale square on the dark canvas)');
  } else if (hfx === '#0b1220') out.skipped.push('back target paint already #0b1220');
} else out.problems.push('back control not found');

// 5. status bar, cloned from DARK_24 so the type and the glyphs match without being redrawn
if (!s.findOne(n => n.type === 'TEXT' && (n.characters || '').trim() === '9:41')) {
  const src = await figma.getNodeByIdAsync(COURSES);
  const donorText = src.findOne(n => n.type === 'TEXT' && (n.characters || '').trim() === '9:41');
  const donorIcons = src.findOne(n => n.name === 'Status icons');
  for (const donor of [donorText, donorIcons]) {
    if (!donor) { out.problems.push('status bar donor missing'); continue; }
    const b = donor.absoluteBoundingBox, srcB = src.absoluteBoundingBox;
    const clone = donor.clone();
    s.appendChild(clone);
    clone.x = b.x - srcB.x; clone.y = b.y - srcB.y;
    out.wired.push('status bar cloned: ' + clone.name);
  }
} else out.skipped.push('status bar already present');

// 6. FAB: 24 pt from the right edge, 24 pt above the safe area; wired to the upload picker
const fab = s.children.find(n => n.type === 'RECTANGLE' && n.absoluteBoundingBox &&
  Math.round(n.width) === FAB.size && Math.round(n.height) === FAB.size);
const plus = s.findOne(n => n.name === 'Icon · plus');
if (!fab) out.problems.push('FAB not found');
else {
  const wantX = FAB.width - FAB.right - FAB.size;                       // 306
  const wantY = FAB.screen - FAB.safeBottom - FAB.aboveSafeArea - FAB.size; // 726
  const fb = fab.absoluteBoundingBox;
  if (Math.round(fb.x - sb.x) !== wantX || Math.round(fb.y - sb.y) !== wantY) {
    fab.x += (sb.x + wantX) - fb.x; fab.y += (sb.y + wantY) - fb.y;
    out.moved.push('FAB -> ' + wantX + ',' + wantY + ' (right margin ' + FAB.right + ', safe-area clearance ' + FAB.aboveSafeArea + ')');
  } else out.skipped.push('FAB already ' + wantX + ',' + wantY);

  // the plus glyph is a separate layer, so it has to travel with the pill or it is left floating
  if (plus) {
    const pb = plus.absoluteBoundingBox;
    const px = Math.round(wantX + (FAB.size - plus.width) / 2);
    const py = Math.round(wantY + (FAB.size - plus.height) / 2);
    if (Math.round(pb.x - sb.x) !== px || Math.round(pb.y - sb.y) !== py) {
      plus.x += (sb.x + px) - pb.x; plus.y += (sb.y + py) - pb.y;
      out.moved.push('plus glyph -> ' + px + ',' + py + ' (centred in the 60 pt pill)');
    } else out.skipped.push('plus glyph already centred in the pill');
  }
  const dest = await figma.getNodeByIdAsync(PICKER);
  if (!dest) out.problems.push('upload picker ' + PICKER + ' missing, FAB left unwired');
  else {
    const r = pushLeft(PICKER);
    for (const n of [fab, plus].filter(Boolean)) {
      if ((n.reactions || []).length) { out.skipped.push('"' + n.name + '" already wired'); continue; }
      try { n.reactions = [JSON.parse(JSON.stringify(r))]; out.wired.push('FAB "' + n.name + '" -> ' + PICKER); }
      catch (e) { out.problems.push('FAB reaction rejected on "' + n.name + '": ' + e.message); }
    }
  }
}

// 7. DARK_24: the Data Structures card opens this screen (nothing linked to it before)
const list = await figma.getNodeByIdAsync(COURSES);
const lb = list.absoluteBoundingBox;
const cardTitle = list.findOne(n => n.type === 'TEXT' && (n.characters || '').trim() === 'Data Structures');
if (!cardTitle) out.problems.push('courses list: "Data Structures" title not found');
else {
  const tb = cardTitle.absoluteBoundingBox;
  const cy = tb.y + tb.height / 2;
  const card = list.children.filter(n => {
    const b = n.absoluteBoundingBox;
    return b && b.y <= cy && b.y + b.height >= cy && b.width >= 300;
  }).sort((a, b) => a.absoluteBoundingBox.width - b.absoluteBoundingBox.width);
  const cluster = [cardTitle].concat(list.children.filter(n => {
    const b = n.absoluteBoundingBox;
    if (!b) return false;
    const inCard = b.y >= card[card.length - 1].absoluteBoundingBox.y - 1 && b.y + b.height <= card[card.length - 1].absoluteBoundingBox.y + card[card.length - 1].absoluteBoundingBox.height + 1;
    return inCard && n !== cardTitle && (n.type === 'TEXT' || n.type === 'RECTANGLE');
  }));
  let newlyWired = 0;
  for (const n of cluster) {
    if ((n.reactions || []).length) { out.skipped.push('courses list "' + n.name + '" already wired'); continue; }
    try { n.reactions = [JSON.parse(JSON.stringify(pushLeft(SCREEN)))]; newlyWired++; }
    catch (e) { out.problems.push('courses list reaction rejected on "' + n.name + '": ' + e.message); }
  }
  if (newlyWired) out.wired.push('courses list: ' + newlyWired + ' of ' + cluster.length + ' nodes on the Data Structures card -> ' + SCREEN);
}

// 8. verification
const t1 = s.findOne(n => n.type === 'TEXT' && (n.characters || '').trim() === 'Data Structures');
const tabs = s.findAll(n => n.type === 'TEXT' && TABS.indexOf((n.characters || '').trim()) >= 0)
  .map(n => n.characters.trim() + '=' + (n.fills[0] && n.fills[0].color ? hexOf(n.fills[0].color) : 'none'));
out.verified.push('title ink ' + hexOf(t1.fills[0].color) + ', tabs ' + tabs.join(' '));
out.verified.push('opaque full-width slabs left: ' + s.children.filter(n => n.type === 'RECTANGLE' && n.absoluteBoundingBox &&
  n.absoluteBoundingBox.width >= sb.width - 2 && n.absoluteBoundingBox.height > 120 &&
  (n.fills || []).some(f => f.type === 'SOLID' && (f.opacity === undefined || f.opacity >= 0.9))).length);
const fb2 = fab && fab.absoluteBoundingBox, gb2 = glyph && glyph.absoluteBoundingBox, hb2 = hit && hit.absoluteBoundingBox;
out.verified.push('FAB ' + Math.round(fb2.x - sb.x) + ',' + Math.round(fb2.y - sb.y) + ' bottom=' + Math.round(fb2.y + fb2.height - sb.y) +
  ' (safe area top ' + (FAB.screen - FAB.safeBottom) + '), reactions=' + (fab.reactions || []).length + '/' + (plus ? (plus.reactions || []).length : 0));
out.verified.push('back target ' + Math.round(hb2.x - sb.x) + ',' + Math.round(hb2.y - sb.y) + ' bottom=' + Math.round(hb2.y + hb2.height - sb.y) +
  ', glyph at ' + Math.round(gb2.x - sb.x) + ',' + Math.round(gb2.y - sb.y) + ', title top 92');
return out;

