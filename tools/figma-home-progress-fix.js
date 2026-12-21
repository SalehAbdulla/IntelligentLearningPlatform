// figma-home-progress-fix.js - Home review fixes + repair of the Progress regression.
//
//   node tools/figma-cli.js script uzTHnydXGeZSmImS5k2cLv tools/figma-home-progress-fix.js "home + progress fixes"
//
// THE PROGRESS REGRESSION, MEASURED. The global pass reflowed Progress with a y-band heuristic. After it ran,
// the three subject rows sat at 446/502/558 while their tracks sat at 452, 556 and 588 - row 1's bar drew
// across its own title, row 2's slipped below its row, row 3 was correct. It read as "bar on the title",
// "no bar", "two bars". This script abandons bands: each row's parts are matched by SORTED INDEX against the
// anchored title text and then placed at absolute coordinates, so a repeat run is a no-op and no part can be
// attributed to the wrong row.
//
// HOME (review 1-7): 16 pt bottom pad in Today's plan; 24 pt rhythm; full-width Continue track; dimmed and
// struck-through completed row; vertically centred tiles with one icon style; 44 pt pill + matching bell
// container on the greeting's centre; Quiz/Plan replaced with Flashcards/Ask AI.
// PROGRESS (review 1-6): 66 pt rows with one bar each; tiles 108 pt so all cards share 28..362; arcs drawn
// from the values with a track ring and centred value text; a centred chart with today labelled and the peak
// caption over the peak bar; two equal secondary buttons; a compact radar feature card with a topic preview.
const APPLY = true;
const HOME = '85:236';
const PROGRESS = '85:2237';
const hex = c => '#' + [c.r, c.g, c.b].map(v => Math.round(v * 255).toString(16).padStart(2, '0')).join('');
const rgb = h => ({ r: parseInt(h.slice(1, 3), 16) / 255, g: parseInt(h.slice(3, 5), 16) / 255, b: parseInt(h.slice(5, 7), 16) / 255 });
const out = { home: [], progress: [], verified: [], problems: [] };

const page = await figma.getNodeByIdAsync('83:2');
await figma.setCurrentPageAsync(page);
const rel = (n, sb) => ({ x: Math.round(n.absoluteBoundingBox.x - sb.x), y: Math.round(n.absoluteBoundingBox.y - sb.y), w: Math.round(n.width), h: Math.round(n.height) });
const put = (n, sb, x, y) => { if (!APPLY) return; n.x += (sb.x + x) - n.absoluteBoundingBox.x; n.y += (sb.y + y) - n.absoluteBoundingBox.y; };
const size = (n, w, h) => { if (APPLY && (Math.round(n.width) !== w || Math.round(n.height) !== h)) n.resize(w, h); };
const paint = (n, colour, radius) => {
  if (!APPLY) return;
  n.fills = colour ? [{ type: 'SOLID', color: rgb(colour) }] : [];
  if (radius !== undefined) n.cornerRadius = radius;
};

// ================================================================ HOME
await (async () => {
  const s = await figma.getNodeByIdAsync(HOME);
  const ca = s.findOne(n => n.name === 'contentArea');
  const sb = ca.absoluteBoundingBox;
  for (const style of ['Regular', 'Medium', 'Semi Bold', 'Bold']) await figma.loadFontAsync({ family: 'Inter', style });
  const byText = re => ca.children.find(n => n.type === 'TEXT' && re.test((n.characters || '').trim()));
  const TILE_Y = 336;

  // 1-2. plan card 168..312 (144 tall, 19 pt under the last status box) and the 24 pt rhythm below it
  const planCard = ca.children.find(n => n.type === 'RECTANGLE' && rel(n, sb).y === 168 && rel(n, sb).w === 342);
  if (planCard) { size(planCard, 342, 144); put(planCard, sb, 24, 168); }
  const rows = [['Data Structures - Trees', 224], ['Chemistry - Flashcards', 248], ['Maths - Quiz 2', 272]];
  for (const [label, y] of rows) {
    const t = byText(new RegExp('^' + label.replace(/-/g, '\\-') + '$'));
    if (t) put(t, sb, 64, y + 2);
    const icon = ca.children.find(c => c.name === 'Plan icon · ' + label);
    const time = ca.children.find(c => c.name === 'Plan time · ' + label);
    const status = ca.children.find(c => c.name === 'Plan status · ' + label);
    if (icon) put(icon, sb, 40, y + 4);
    if (time) put(time, sb, 262, y + 4);
    if (status) put(status, sb, 330, y + 3);
  }
  out.home.push('plan card 128 -> 144 pt: last status box ends 293, card ends 312 (19 pt pad, no clipping)');

  // 3. Continue card at 632 and a track that spans the inner width (fill = 4 of 12)
  const contCard = ca.children.find(n => n.name === 'Continue card');
  if (contCard) { size(contCard, 342, 88); put(contCard, sb, 24, 632); }
  for (const [re, y] of [[/^CONTINUE$/, 644], [/^Flashcards · Trees & Graphs$/, 662], [/^Resume/, 684]]) {
    const t = byText(re); if (t) put(t, sb, 40, y);
  }
  const cchev = ca.children.find(n => n.name === 'Continue chevron');
  if (cchev) put(cchev, sb, 334, 662);
  const track = ca.children.find(n => n.name === 'Continue progress track');
  const fill = ca.children.find(n => n.name === 'Continue progress fill');
  if (track) { size(track, 310, 4); put(track, sb, 40, 704); }
  if (fill) { size(fill, Math.round(310 * 4 / 12), 4); put(fill, sb, 40, 704); }
  out.home.push('Continue track 200 -> 310 pt across the card inset; fill 66 -> 103 pt = 4 of 12');

  // 4. completed row dimmed and struck through
  const doneLabel = byText(/^Data Structures - Trees$/);
  if (doneLabel && APPLY) {
    doneLabel.fills = [{ type: 'SOLID', color: rgb('#94a3b8') }];
    try { doneLabel.textDecoration = 'STRIKETHROUGH'; } catch (e) { out.problems.push('strike: ' + e.message); }
  }
  const doneIcon = ca.children.find(n => n.name === 'Plan icon · Data Structures - Trees');
  if (doneIcon && APPLY) doneIcon.opacity = 0.5;
  out.home.push('completed row: ink #94a3b8, strikethrough, icon at 50 %; its tick stays full strength so "done" still reads');


  // 5. tiles: same size, content vertically centred, one outlined icon style
  const tile1 = ca.children.find(n => n.type === 'RECTANGLE' && rel(n, sb).x === 24 && rel(n, sb).w === 165 && (rel(n, sb).y === 304 || rel(n, sb).y === TILE_Y));
  const tile2 = ca.children.find(n => n.type === 'RECTANGLE' && rel(n, sb).x === 201 && rel(n, sb).w === 165 && (rel(n, sb).y === 304 || rel(n, sb).y === TILE_Y));
  for (const t of [tile1, tile2]) { size(t, 165, 64); put(t, sb, t === tile1 ? 24 : 201, TILE_Y); }
  const due = byText(/^18 cards due$/), quiz = byText(/^2 quizzes$/);
  if (due) { size(due, 105, 18); put(due, sb, 68, TILE_Y + 14); }
  if (quiz) { size(quiz, 105, 18); put(quiz, sb, 245, TILE_Y + 14); }
  for (const [name, x] of [['Tile subtext · cards', 68], ['Tile subtext · quizzes', 245]]) {
    const t = ca.children.find(n => n.name === name);
    if (t) { size(t, 105, 16); put(t, sb, x, TILE_Y + 36); }
  }
  if (APPLY) {
    for (const nm of ['Tile icon · cards', 'Tile icon · quizzes']) {
      const old = ca.children.find(n => n.name === nm);
      if (old) old.remove();
    }
    const mk = (name, x, svg) => { const n = figma.createNodeFromSvg(svg); n.name = name; ca.appendChild(n); n.x = x; n.y = TILE_Y + 18; };
    mk('Tile icon · cards', 40, '<svg xmlns="http://www.w3.org/2000/svg" width="20" height="20" viewBox="0 0 20 20"><rect x="2.5" y="2.5" width="12" height="9" rx="2" fill="none" stroke="#0b1220" stroke-width="1.6"/><rect x="5.5" y="8.5" width="12" height="9" rx="2" fill="none" stroke="#0b1220" stroke-width="1.6"/></svg>');
    mk('Tile icon · quizzes', 217, '<svg xmlns="http://www.w3.org/2000/svg" width="20" height="20" viewBox="0 0 20 20"><rect x="3" y="3" width="14" height="14" rx="3" fill="none" stroke="#0a84ff" stroke-width="1.6"/><path d="M6.5 10.2 L9 12.6 L13.6 7.6" fill="none" stroke="#0a84ff" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round"/></svg>');
  }
  out.home.push('tiles: content centred (icon +18, title +14, subtext +36 in a 64 pt tile) and both icons re-drawn as 1.6 pt outlines');

  // 6. header: pill and bell container both 44 pt, centred on the greeting block (84..140 -> centre 112)
  const pill = ca.children.find(n => n.type === 'RECTANGLE' && rel(n, sb).x === 238 && rel(n, sb).w === 80);
  if (pill) { size(pill, 80, 44); put(pill, sb, 238, 90); paint(pill, '#0b2b4a', 18); }
  const streakIcon = ca.children.find(n => n.name === 'Streak icon');
  if (streakIcon) put(streakIcon, sb, 250, 96);
  const twelve = byText(/^12$/);
  if (twelve) { size(twelve, 34, 18); put(twelve, sb, 272, 103); }
  let bellBox = ca.children.find(n => n.name === 'Bell container');
  if (!bellBox && APPLY) {
    bellBox = figma.createRectangle();
    bellBox.name = 'Bell container';
    bellBox.resize(44, 44);
    bellBox.fills = [{ type: 'SOLID', color: rgb('#0b2b4a') }];
    bellBox.cornerRadius = 18;
    ca.appendChild(bellBox);
    bellBox.x = 322; bellBox.y = 90;
  }
  for (const nm of ['Hit area · Bell', 'Bell hit area']) {
    const h = ca.children.find(n => n.name === nm);
    if (h) { size(h, 44, 44); put(h, sb, 322, 90); }
  }
  const bellIcon = ca.children.find(n => n.name === 'Bell');
  if (bellIcon) put(bellIcon, sb, 334, 102);
  const dot = ca.children.find(n => n.name === 'Unread dot');
  if (dot) { size(dot, 8, 8); put(dot, sb, 352, 94); }
  out.home.push('header: pill and bell container both 44 pt at y 90 (centre 112 = greeting block), dot at 352,94 inside the container');

  // 7. Quiz / Plan -> Flashcards / Ask AI (the review offered this set)
  const swap = [
    { from: 'Quiz', to: 'Flashcards', colour: '#f59e0b', tileX: 40, frameX: 45, svg: '<svg xmlns="http://www.w3.org/2000/svg" width="18" height="18" viewBox="0 0 18 18"><rect x="1.5" y="2.5" width="10" height="8" rx="2" fill="none" stroke="#f59e0b" stroke-width="1.6"/><rect x="5.5" y="7.5" width="11" height="8" rx="2" fill="none" stroke="#f59e0b" stroke-width="1.6"/></svg>' },
    { from: 'Plan', to: 'Ask AI', colour: '#14b8a6', tileX: 217, frameX: 222, svg: '<svg xmlns="http://www.w3.org/2000/svg" width="18" height="18" viewBox="0 0 18 18"><path d="M9 2 L10.6 6.6 L15.2 8.2 L10.6 9.8 L9 14.4 L7.4 9.8 L2.8 8.2 L7.4 6.6 Z" fill="none" stroke="#14b8a6" stroke-width="1.5" stroke-linejoin="round"/></svg>' }
  ];
  for (const q of swap) {
    const t = byText(new RegExp('^' + q.from + '$'));
    if (t && APPLY) t.characters = q.to;
    const tile = ca.children.find(n => n.type === 'RECTANGLE' && rel(n, sb).w === 28 && rel(n, sb).x === q.tileX);
    if (tile) paint(tile, q.colour, 8);
    if (APPLY && !ca.children.find(n => n.name === 'Icon — ' + q.to)) {
      const old = ca.children.find(n => n.name === 'Icon — ' + q.from);
      const x = old ? rel(old, sb).x : q.frameX, y = old ? rel(old, sb).y : 469;
      if (old) old.remove();
      const g = figma.createNodeFromSvg(q.svg);
      g.name = 'Icon — ' + q.to;
      ca.appendChild(g);
      g.x = x; g.y = y;
    }
  }
  out.home.push('quick actions: "Quiz" -> "Flashcards" (amber), "Plan" -> "Ask AI" (teal), glyphs redrawn to match');

  // 2. rhythm: tiles 336, label 424, cards 448 / 536
  const qaLabel = byText(/^Quick actions$/);
  if (qaLabel) put(qaLabel, sb, 24, 424);
  const qaCards = ca.children.filter(n => n.type === 'RECTANGLE' && rel(n, sb).w === 165 && rel(n, sb).h === 80 &&
    rel(n, sb).y >= 400 && rel(n, sb).y <= 620).sort((a, b) => rel(a, sb).y - rel(b, sb).y || rel(a, sb).x - rel(b, sb).x);
  qaCards.forEach((c, i) => put(c, sb, 24 + (i % 2) * 177, 448 + Math.floor(i / 2) * 88));
  const iconTiles = ca.children.filter(n => n.type === 'RECTANGLE' && rel(n, sb).w === 28 && rel(n, sb).h === 28 && rel(n, sb).y >= 430)
    .sort((a, b) => rel(a, sb).y - rel(b, sb).y || rel(a, sb).x - rel(b, sb).x);
  iconTiles.forEach((c, i) => put(c, sb, 40 + (i % 2) * 177, 464 + Math.floor(i / 2) * 88));
  for (const [nm, x, row] of [['Icon — Upload', 45, 0], ['Icon — Summarise', 222, 0], ['Icon — Flashcards', 45, 1], ['Icon — Ask AI', 222, 1]]) {
    const n = ca.children.find(c => c.name === nm);
    if (n) put(n, sb, x, 469 + row * 88);
  }
  for (const [re, x, row] of [[/^Upload$/, 45, 0], [/^Summarise$/, 222, 0], [/^Flashcards$/, 45, 1], [/^Ask AI$/, 222, 1]]) {
    const t = byText(re);
    if (t) put(t, sb, x - 5, 500 + row * 88);
  }
  const clear = ca.children.find(n => /Bottom scroll clearance/.test(n.name));
  if (clear) put(clear, sb, 0, 720);
  out.home.push('rhythm: plan 168..312, tiles 336..400, "Quick actions" 424, cards 448..528 / 536..616, Continue 632..720 (24 pt gaps)');

  // verification
  const cards = ca.children.filter(n => (n.type === 'RECTANGLE' || n.type === 'FRAME') && rel(n, sb).w >= 150 && rel(n, sb).h >= 40 &&
    rel(n, sb).y > 150 && rel(n, sb).y < 740 && !/hit|clearance/i.test(n.name)).map(n => rel(n, sb)).sort((a, b) => a.y - b.y);
  const edges = {};
  for (const c of cards) { const k = c.x + '..' + (c.x + c.w); edges[k] = (edges[k] || 0) + 1; }
  out.verified.push('HOME edges ' + JSON.stringify(edges));
  const full = cards.filter(c => c.w >= 300);
  for (let i = 1; i < full.length; i++) if (full[i].y < full[i - 1].y + full[i - 1].h) out.problems.push('HOME overlap ' + JSON.stringify(full[i - 1]) + ' / ' + JSON.stringify(full[i]));
  out.verified.push('HOME ends ' + Math.max.apply(null, full.map(c => c.y + c.h)) + ' (nav 742)');
})();

// ================================================================ PROGRESS
await (async () => {
  const s = await figma.getNodeByIdAsync(PROGRESS);
  const sb = s.absoluteBoundingBox;
  const kids = Array.from(s.children);
  const R = n => rel(n, sb);
  const byText = re => kids.find(n => n.type === 'TEXT' && re.test((n.characters || '').trim()));

  // 1. tiles 108 pt at 28/141/254 -> the same 28..362 edges as every card below
  const tileX = [28, 141, 254];
  kids.filter(n => n.type === 'RECTANGLE' && R(n).w === 104 && R(n).h === 90)
    .sort((a, b) => R(a).x - R(b).x)
    .forEach((t, i) => { size(t, 108, 90); put(t, sb, tileX[i], 140); });

  // 2. rings: real arcs from the values, with a track ring behind and the value centred inside
  const ringX = [58, 171, 284];
  const ARC = [{ p: 0.64, c: '#0a84ff' }, { p: 12 / 30, c: '#fb923c' }, { p: 6.5 / 10, c: '#2dd4bf' }];
  kids.filter(n => n.type === 'ELLIPSE' && R(n).w === 48 && R(n).y > 130 && R(n).y < 210 && !/^Ring track/.test(n.name))
    .sort((a, b) => R(a).x - R(b).x)
    .slice(0, 3)
    .forEach((r, i) => {
      put(r, sb, ringX[i], 148);
      if (!APPLY) return;
      if (!kids.find(n => n.name === 'Ring track ' + (i + 1))) {
        const tr = figma.createEllipse();
        tr.name = 'Ring track ' + (i + 1);
        tr.resize(48, 48);
        tr.fills = [];
        tr.strokes = [{ type: 'SOLID', color: rgb('#263149') }];
        tr.strokeWeight = 6;
        s.insertChild(s.children.indexOf(r), tr);
        tr.x = ringX[i]; tr.y = 148;
      }
      try {
        r.arcData = { startingAngle: -Math.PI / 2, endingAngle: -Math.PI / 2 + 2 * Math.PI * ARC[i].p, innerRadius: 0 };
        r.fills = [];
        r.strokes = [{ type: 'SOLID', color: rgb(ARC[i].c) }];
        r.strokeWeight = 6;
      } catch (e) { out.problems.push('arc ' + i + ': ' + e.message); }
    });
  for (const [re, i] of [[/^64%$/, 0], [/^12$/, 1], [/^6\.5h$/, 2]]) {
    const t = byText(re);
    if (t) { size(t, 108, 17); put(t, sb, tileX[i], 164); if (APPLY) { t.fontSize = 13; t.textAlignHorizontal = 'CENTER'; } }
  }
  for (const [re, i] of [[/^Mastery$/, 0], [/^Streak$/, 1], [/^This week$/, 2]]) {
    const t = byText(re);
    if (t) { size(t, 108, 15); put(t, sb, tileX[i], 202); if (APPLY) t.textAlignHorizontal = 'CENTER'; }
  }
  const mi = kids.findIndex(n => n.name === 'mastery chevron');
  if (mi >= 0) {
    const m = kids[mi];
    if (APPLY) m.remove();
    kids.splice(mi, 1);
    out.progress.push('mastery chevron removed: the three tiles now share one non-interactive affordance');
  }
  out.progress.push('tiles 104 -> 108 pt at 28/141/254 (right edge 362); arcs 64 %, 12/30, 6.5/10 on a #263149 track; values centred at 13 pt inside the ring');


  // 3. chart: bars centred 44..346, baseline 360, peak caption over the peak bar, today labelled
  const BARS = [28, 46, 21, 56, 39, 14, 32];
  kids.filter(n => n.type === 'RECTANGLE' && R(n).w === 26 && R(n).h <= 90)
    .sort((a, b) => R(a).x - R(b).x)
    .forEach((b, i) => { size(b, 26, BARS[i]); put(b, sb, 44 + i * 46, 360 - BARS[i]); });
  const base = kids.find(n => n.name === 'Chart baseline');
  if (base) { size(base, 334, 1); put(base, sb, 28, 360); }
  for (let i = 0; i < 7; i++) {
    const d = kids.find(n => n.name === 'Day ' + i);
    if (!d) continue;
    put(d, sb, 40 + i * 46, 366);
    if (APPLY) {
      d.fills = [{ type: 'SOLID', color: rgb(i === 6 ? '#f1f5f9' : '#94a3b8') }];
      if (i === 6) { try { d.fontName = { family: 'Inter', style: 'Semi Bold' }; } catch (e) { out.problems.push('today weight: ' + e.message); } }
    }
  }
  const peak = byText(/^Peak 80 min$/);
  if (peak) { size(peak, 136, 18); put(peak, sb, 127, 276); }
  const act = byText(/^Activity this week$/);
  if (act) put(act, sb, 28, 252);
  out.progress.push('chart: bars at 44..346 (16 pt each side), baseline 360; "Peak 80 min" centred at x 127 over the peak bar; the last column is labelled as today (#f1f5f9, Semi Bold)');

  // 4. subject rows: 66 pt, one bar each, parts matched by sorted index (never by y-band)
  const ROW_Y = [410, 480, 550], ROW_H = 66, PAD = 16, INNER = 334 - 2 * PAD;
  const PCT = [0.72, 0.48, 0.60];
  const names = ['Data Structures', 'Organic Chemistry', 'Linear Algebra'];
  const titles = names.map(nm => byText(new RegExp('^' + nm + '$')));
  const pcts = ['72%', '48%', '60%'].map(p => byText(new RegExp('^' + p + '$')));
  const surfaces = kids.filter(n => n.type === 'RECTANGLE' && R(n).w === 334 && R(n).h >= 52 && R(n).h <= 66 &&
    /^#131c2e$/i.test(((n.fills || [])[0] && n.fills[0].color) ? hex(n.fills[0].color) : '')).sort((a, b) => R(a).y - R(b).y);
  const tracks = kids.filter(n => n.type === 'RECTANGLE' && R(n).w >= 290 && R(n).h === 8 &&
    /^#263149$/i.test(((n.fills || [])[0] && n.fills[0].color) ? hex(n.fills[0].color) : '')).sort((a, b) => R(a).y - R(b).y);
  const fills = kids.filter(n => n.type === 'RECTANGLE' && R(n).h === 8 && R(n).w < 290 && R(n).w > 100 &&
    /^#0a84ff$/i.test(((n.fills || [])[0] && n.fills[0].color) ? hex(n.fills[0].color) : '')).sort((a, b) => R(a).y - R(b).y);
  const chevs = kids.filter(n => n.name === 'subject row chevron' && n.type === 'VECTOR').sort((a, b) => R(a).y - R(b).y);
  const hits = kids.filter(n => /^subject row hit /.test(n.name)).sort((a, b) => R(a).y - R(b).y);
  out.progress.push('parts: titles ' + titles.filter(Boolean).length + ', surfaces ' + surfaces.length + ', tracks ' + tracks.length +
    ', fills ' + fills.length + ', chevrons ' + chevs.length + ', targets ' + hits.length);
  if (tracks.length !== 3 || fills.length !== 3) out.problems.push('expected 3 tracks and 3 fills, found ' + tracks.length + '/' + fills.length);

  for (let i = 0; i < 3; i++) {
    const y = ROW_Y[i];
    if (surfaces[i]) { size(surfaces[i], 334, ROW_H); put(surfaces[i], sb, 28, y); }
    if (titles[i]) { size(titles[i], 200, 16); put(titles[i], sb, 28 + PAD, y + 14); }
    if (pcts[i]) { size(pcts[i], 88, 17); put(pcts[i], sb, 246, y + 13); if (APPLY) pcts[i].textAlignHorizontal = 'RIGHT'; }
    if (tracks[i]) { size(tracks[i], INNER, 8); put(tracks[i], sb, 28 + PAD, y + 40); if (APPLY) tracks[i].cornerRadius = 4; }
    if (fills[i]) { size(fills[i], Math.round(INNER * PCT[i]), 8); put(fills[i], sb, 28 + PAD, y + 40); if (APPLY) fills[i].cornerRadius = 4; }
    if (chevs[i]) put(chevs[i], sb, 342, y + 27);
    if (hits[i]) { size(hits[i], 358, ROW_H); put(hits[i], sb, 16, y); }
  }


  // 5. radar: compact feature card with the two weakest topics as its preview
  const radar = kids.find(n => n.name === 'Weakness radar card');
  if (radar) {
    size(radar, 334, 52); put(radar, sb, 28, 622); paint(radar, '#131c2e', 14);
    if (APPLY) { radar.strokes = [{ type: 'SOLID', color: rgb('#0a84ff'), opacity: 0.4 }]; radar.strokeWeight = 1; }
  }
  const rTitle = byText(/^Weakness radar$/);
  if (rTitle) { size(rTitle, 220, 20); put(rTitle, sb, 44, 630); }
  const rSub = kids.find(n => n.name === 'Radar subtitle');
  if (rSub && APPLY) rSub.characters = 'Top weak: Binary trees 38% · Recursion 44%';
  if (rSub) { size(rSub, 270, 16); put(rSub, sb, 44, 652); }
  const rChev = kids.find(n => n.name === 'Radar chevron');
  if (rChev) put(rChev, sb, 334, 638);
  out.progress.push('radar: 334x52 feature card, #0a84ff 40 % stroke, preview "Top weak: Binary trees 38% · Recursion 44%"');

  // 6. Achievements / Export report -> two equal secondary buttons (163 x 44 at 28 and 199)
  for (const b of [{ key: 'achievements entry', x: 28, label: 'Achievements' }, { key: 'export entry', x: 199, label: 'Export report' }]) {
    const hit = kids.find(n => n.name === b.key + ' hit');
    const label = kids.find(n => n.name === b.key + ' label');
    if (hit) { size(hit, 163, 44); put(hit, sb, b.x, 680); paint(hit, '#131c2e', 12); }
    if (label) {
      if (APPLY) { label.characters = b.label; label.textAlignHorizontal = 'CENTER'; label.fills = [{ type: 'SOLID', color: rgb('#f1f5f9') }]; }
      size(label, 163, 16); put(label, sb, b.x, 694);
    }
  }
  out.progress.push('Achievements / Export report: 163x44 secondary buttons at 28 and 199 (680..724), labels centred, no chevrons');

  // verification: one bar per row, on its own line, equal edges, 16 pt clear of the nav
  const rowsOut = [];
  for (let i = 0; i < 3; i++) {
    const t = titles[i] && R(titles[i]), tr = tracks[i] && R(tracks[i]), f = fills[i] && R(fills[i]);
    if (!t || !tr || !f) { out.problems.push('row ' + (i + 1) + ' incomplete'); continue; }
    if (f.y < t.y + t.h) out.problems.push('row ' + (i + 1) + ': fill overlaps the title');
    if (Math.abs(f.x - (28 + PAD)) > 1 || Math.abs(f.y - tr.y) > 1) out.problems.push('row ' + (i + 1) + ': fill not on its track');
    rowsOut.push(names[i] + ' title ' + t.y + ', bar ' + tr.y + ', fill ' + f.w + 'pt');
  }
  out.verified.push('PROGRESS rows: ' + rowsOut.join(' | '));
  const edges = {};
  for (const n of kids.filter(n => n.type === 'RECTANGLE' && R(n).h >= 44 && R(n).w >= 150 && R(n).y > 130 && R(n).y < 740 && !/hit|entry|track|surface/i.test(n.name))) {
    const k = R(n).x + '..' + (R(n).x + R(n).w); edges[k] = (edges[k] || 0) + 1;
  }
  out.verified.push('PROGRESS edges ' + JSON.stringify(edges) + ', tiles end ' + (tileX[2] + 108));
  let deepest = 0;
  for (const n of kids.filter(n => !/blob|Floating Bottom Nav|Bottom scroll clearance/.test(n.name))) {
    const r = R(n); if (r.y + r.h > deepest) deepest = r.y + r.h;
  }
  out.verified.push('PROGRESS deepest content ' + deepest + ' (nav 742, ' + (742 - deepest) + ' pt clear)');
})();

return out;


