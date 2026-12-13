// figma-global-home.js - global pass on the five tab screens + the Home restyle.
//
//   node tools/figma-cli.js script uzTHnydXGeZSmImS5k2cLv tools/figma-global-home.js "global pass + home"
//
// DECISIONS TAKEN WITH THE OWNER
//   · contrast: dropped for these five screens (the inks here already measure 7.3:1 / 12.6:1 / 10:1);
//     the genuine failures are the F17 Recall Space runs, deferred;
//   · font floor: 12 pt everywhere except the nav labels, which stay 11 pt as the single documented exception;
//   · side margin: 24 pt on Home so every card runs 24..366 - the bell target already ends at 366, so the
//     header was on 24 while the cards sat on 28 (334 wide). The other four screens are verified per-screen
//     uniform now and move to 24 in their own pass, so no screen is left half-migrated;
//   · no new screens, no brand changes, nav untouched.
//
// HOME CHANGES (each with the reason in the changelog row it produces)
//   1. streak pill 238,92 80x36 -> 238,70 80x44 so its centre matches the bell's 92, plus an 8 pt unread dot;
//   2. tiles 160/162 wide -> 165/165, each with a 20 pt icon and a duration subtext; the orange one keeps the
//      only accent fill, so "18 cards due" stays the single primary CTA;
//   3. Today's plan gains a "1 of 3 done" counter, a 4 pt progress bar, a subject icon, a duration and a
//      18 pt status box per row, replacing the three undifferentiated bullets;
//   4. Continue card 76 -> 88 tall: it now resumes the unfinished deck (progress bar, "4 of 12 cards",
//      "4 min left") instead of repeating the due-cards count;
//   5. quick-action grid 158 wide at 28/196 -> 165 wide at 24/201, so it shares the card edges above it.
const APPLY = true;
const HOME = '85:236';
const FOUR = [['85:565', 'Library'], ['85:2336', 'Study'], ['85:2237', 'Progress'], ['85:285', 'Profile']];
const NAV_LABELS = /^(Home|Library|Study|Progress|Profile)$/;
const CARD_LEFT = 24, CARD_RIGHT = 366, CARD_W = CARD_RIGHT - CARD_LEFT;   // 342
const hex = c => '#' + [c.r, c.g, c.b].map(v => Math.round(v * 255).toString(16).padStart(2, '0')).join('');
const rgb = h => ({ r: parseInt(h.slice(1, 3), 16) / 255, g: parseInt(h.slice(3, 5), 16) / 255, b: parseInt(h.slice(5, 7), 16) / 255 });
const out = { grid: [], type: [], strokes: [], home: [], reflow: [], verified: [], skipped: [], problems: [] };

const page = await figma.getNodeByIdAsync('83:2');
await figma.setCurrentPageAsync(page);

const box = n => n.absoluteBoundingBox;
const setX = (n, absX, sb) => { n.x += absX - box(n).x; };
const setY = (n, absY, sb) => { n.y += absY - box(n).y; };
const setW = (n, w) => { if (Math.round(n.width) !== w) n.resize(w, n.height); };
const setPos = (n, x, y, sb) => { setX(n, sb.x + x, sb); setY(n, sb.y + y, sb); };
const text = (s, re) => s.findAll(n => n.type === 'TEXT' && re.test((n.characters || '').trim()));

// ---- font floor: 12 pt, except the five nav labels which the nav spec pins at 11 pt
for (const [id, key] of [[HOME, 'Home']].concat(FOUR)) {
  const s = await figma.getNodeByIdAsync(id);
  for (const t of s.findAll(n => n.type === 'TEXT' && n.fontSize && n.fontSize < 12)) {
    if (NAV_LABELS.test((t.characters || '').trim())) { out.skipped.push(key + ' nav label "' + t.characters.trim() + '" stays 11 pt (documented exception)'); continue; }
    const before = t.fontSize;
    if (APPLY) { try { t.fontSize = 12; } catch (e) { out.problems.push(key + ' font bump failed: ' + e.message); continue; } }
    out.type.push(key + ' "' + (t.characters || '').trim().slice(0, 18) + '" ' + before + ' -> 12');
  }
}

// ---- one icon stroke weight: 1 pt, the modal value across the five screens (60 of 95 stroked vectors)
for (const [id, key] of [[HOME, 'Home']].concat(FOUR)) {
  const s = await figma.getNodeByIdAsync(id);
  let n = 0;
  for (const v of s.findAll(x => x.type === 'VECTOR')) {
    const w = v.strokeWeight;
    if (typeof w !== 'number' || Math.abs(w - 1) < 0.01) continue;
    if (APPLY) { try { v.strokeWeight = 1; } catch (e) { out.problems.push(key + ' stroke weight failed: ' + e.message); continue; } }
    n++;
  }
  if (n) out.strokes.push(key + ': ' + n + ' icon strokes -> 1 pt');
  else out.skipped.push(key + ': strokes already 1 pt');
}


// ---- per-screen edge check: report each card's left edge so drift is visible, not assumed
for (const [id, key] of [[HOME, 'Home']].concat(FOUR)) {
  const s = await figma.getNodeByIdAsync(id);
  const sb = s.absoluteBoundingBox;
  const lefts = {};
  for (const n of s.findAll(x => (x.type === 'RECTANGLE' || x.type === 'FRAME') && x.absoluteBoundingBox &&
    x.absoluteBoundingBox.width >= 150 && x.absoluteBoundingBox.height >= 40 &&
    (x.absoluteBoundingBox.y - sb.y) > 120 && (x.absoluteBoundingBox.y - sb.y) < 740 &&
    !/hit area/i.test(x.name))) {
    const f = ((Array.isArray(n.fills) ? n.fills : []) || [])[0];
    const hx = f && f.color ? hex(f.color) : '';
    if (!/^#(131c2e|0b1220|0b2b4a|10233a|263149)$/i.test(hx)) continue;
    const l = Math.round(n.absoluteBoundingBox.x - sb.x);
    lefts[l] = (lefts[l] || 0) + 1;
  }
  out.grid.push(key + ': card left edges ' + JSON.stringify(lefts));
}

// ---- bottom clearance: Progress and Profile reflow so nothing sits behind the nav (top edge 742)
const shift = (n, dx, dy) => { n.x += dx; n.y += dy; };

// Progress: absolute targets, so re-running cannot shift the screen twice.
//   bars keep their heights but share one baseline (394); the day labels sit at 400, the section title at
//   424, the three subject rows at 446/502/558, the radar card at 618, and the two entries at 682..726.
{
  const s = await figma.getNodeByIdAsync('85:2237');
  const sb = s.absoluteBoundingBox;
  const relY = n => Math.round(n.absoluteBoundingBox.y - sb.y);
  const putY = (n, absY) => { if (APPLY) n.y += absY - relY(n); };
  const done = [];

  for (const b of s.findAll(n => n.type === 'RECTANGLE' && n.absoluteBoundingBox && Math.round(n.width) === 26 &&
    /^#(0b2b4a|0a84ff)$/i.test(((n.fills || [])[0] && n.fills[0].color) ? hex(n.fills[0].color) : ''))) {
    const target = 394 - Math.round(b.height);
    if (relY(b) !== target) { putY(b, target); done.push('bar@' + Math.round(b.x - sb.x) + ' ->' + target); }
  }
  for (const n of s.children.filter(x => x.name === 'Chart baseline')) putY(n, 394);
  for (const n of s.children.filter(x => /^Day \d$/.test(x.name))) putY(n, 400);
  for (const n of s.children.filter(x => x.name === 'Subjects in progress')) putY(n, 424);

  const surfaces = s.children.filter(n => n.type === 'RECTANGLE' && n.absoluteBoundingBox &&
    Math.round(n.width) === 334 && Math.round(n.height) === 52 && /^#131c2e$/i.test(((n.fills || [])[0] && n.fills[0].color) ? hex(n.fills[0].color) : ''))
    .sort((a, b) => relY(a) - relY(b));
  surfaces.forEach((surface, i) => {
    const top = relY(surface), target = 446 + i * 56, dy = target - top;
    if (dy === 0) return;
    for (const n of s.children) {
      const y = relY(n);
      if (y >= top - 2 && y <= top + 54 && !/blob|Weakness|Radar/.test(n.name)) { if (APPLY) n.y += dy; }
    }
    done.push('subjects row ' + i + ' ' + top + ' -> ' + target);
  });

  const radar = s.children.filter(n => /Weakness radar card|^Radar /.test(n.name));
  for (const n of radar) {
    const off = { 'Weakness radar card': 0, 'Radar title': 14, 'Radar subtitle': 36, 'Radar chevron': 20 }[n.name];
    if (off === undefined) continue;
    putY(n, 618 + off);
  }
  for (const n of s.children.filter(x => /achievements entry hit|export entry hit/.test(x.name))) putY(n, 682);
  for (const n of s.children.filter(x => /achievements entry label|export entry label/.test(x.name))) putY(n, 695);
  out.reflow.push('Progress absolute: baseline 394, day labels 400, rows 446/502/558, radar 618, entries 682..726' +
    (done.length ? ' (' + done.length + ' moved this run)' : ' (already in place)'));
}

// Profile: five 50 pt rows -> 48 pt rows at a 56 pt pitch from 452, so the last ends at 724
{
  const s = await figma.getNodeByIdAsync('85:285');
  const sb = s.absoluteBoundingBox;
  const rows = ['Profile details', 'Notifications', 'Accessibility', 'Language', 'Subscription'];
  rows.forEach((label, i) => {
    const t = s.findOne(n => n.type === 'TEXT' && (n.characters || '').trim() === label);
    if (!t) { out.problems.push('Profile row "' + label + '" missing'); return; }
    const top = Math.round(t.absoluteBoundingBox.y - sb.y) - 15;
    const target = 452 + i * 56;
    const dy = target - top;
    const hit = s.findOne(n => n.name === 'Hit area · ' + label);
    const surface = s.children.find(n => n.type === 'RECTANGLE' && n.absoluteBoundingBox &&
      Math.abs((n.absoluteBoundingBox.y - sb.y) - top) < 2 && Math.round(n.width) === 334);
    const chev = s.children.find(n => n.name === 'Icon · chevron-right' && n.absoluteBoundingBox &&
      Math.abs((n.absoluteBoundingBox.y - sb.y) - (top + 13)) < 3);
    for (const n of [t, hit, surface, chev].filter(Boolean)) {
      if (!APPLY) continue;
      shift(n, 0, dy);
      if (n === surface) n.resize(334, 48);
      else if (n === hit) n.resize(358, 48);      // the row target keeps its documented 12 pt overhang
    }
    out.reflow.push('Profile: ' + label + ' ' + top + ' -> ' + target + ' (48 pt row)');
  });
}

// a 96 pt clearance marker on both, matching Home's existing frame, inserted before the nav instance
for (const [id, top] of [['85:2237', 726], ['85:285', 724]]) {
  const s = await figma.getNodeByIdAsync(id);
  if (s.findOne(n => /Bottom scroll clearance/.test(n.name))) { out.skipped.push(id + ' clearance already present'); continue; }
  if (!APPLY) continue;
  const navIdx = s.children.findIndex(n => /Floating Bottom Nav/.test(n.name));
  const marker = figma.createFrame();
  marker.name = 'Bottom scroll clearance 96';
  marker.fills = [];
  marker.resize(390, 96);
  s.insertChild(navIdx < 0 ? s.children.length : navIdx, marker);
  marker.x = 0; marker.y = top;
  out.reflow.push(id + ': "Bottom scroll clearance 96" at y ' + top);
}


// ---- HOME
{
  const s = await figma.getNodeByIdAsync(HOME);
  const ca = s.findOne(n => n.name === 'contentArea');
  const sb = ca.absoluteBoundingBox;
  const rel = n => ({ x: Math.round(n.absoluteBoundingBox.x - sb.x), y: Math.round(n.absoluteBoundingBox.y - sb.y), w: Math.round(n.width), h: Math.round(n.height) });
  const byText = re => ca.children.find(n => n.type === 'TEXT' && re.test((n.characters || '').trim()));
  const rectAt = (x, y, w) => ca.children.find(n => n.type === 'RECTANGLE' && n.absoluteBoundingBox &&
    Math.abs(rel(n).x - x) < 3 && Math.abs(rel(n).y - y) < 3 && Math.abs(rel(n).w - w) < 4);

  for (const style of ['Regular', 'Medium', 'Semi Bold', 'Bold']) {
    try { await figma.loadFontAsync({ family: 'Inter', style }); } catch (e) { out.problems.push('font ' + style + ': ' + e.message); }
  }
  const freshText = (content, o) => {
    const t = figma.createText();
    t.name = o.name || content;
    t.fontName = { family: 'Inter', style: o.style || 'Regular' };
    t.characters = content;
    t.fontSize = o.size || 12;
    t.fills = [{ type: 'SOLID', color: rgb(o.color || '#cbd5e1'), opacity: o.opacity === undefined ? 1 : o.opacity }];
    if (o.align) t.textAlignHorizontal = o.align;
    ca.appendChild(t);
    t.resize(o.w, o.h || 16);
    t.x = o.x; t.y = o.y;
    return t;
  };
  const freshRect = (o) => {
    const r = figma.createRectangle();
    r.name = o.name || 'Rectangle';
    r.fills = o.color ? [{ type: 'SOLID', color: rgb(o.color), opacity: o.opacity === undefined ? 1 : o.opacity }] : [];
    if (o.stroke) { r.fills = []; r.strokes = [{ type: 'SOLID', color: rgb(o.stroke) }]; r.strokeWeight = o.strokeWeight || 1.5; }
    ca.appendChild(r);
    r.resize(o.w, o.h);
    if (o.radius) r.cornerRadius = o.radius;
    r.x = o.x; r.y = o.y;
    return r;
  };

  // 1. header: pill 44 pt tall on the bell's centre (92) + unread dot
  const pill = rectAt(238, 92, 80) || ca.children.find(n => n.type === 'RECTANGLE' && n.absoluteBoundingBox &&
    rel(n).x === 238 && rel(n).w === 80 && rel(n).h === 44);
  if (pill) { if (APPLY) pill.resize(80, 44); setPos(pill, 238, 70, sb); out.home.push('streak pill 238,92 80x36 -> 238,70 80x44 (centre 92 = the bell target centre)'); }
  const twelve = byText(/^12$/);
  if (twelve) { setPos(twelve, 260, 83, sb); out.home.push('streak "12" -> y 83, centred in the 44 pt pill'); }
  const streakIcon = s.findOne(n => n.name === 'Streak icon');
  if (streakIcon) setPos(streakIcon, 239, 84, sb);
  if (APPLY && !ca.findOne(n => n.name === 'Unread dot')) {
    const dot = figma.createEllipse();
    dot.name = 'Unread dot';
    dot.fills = [{ type: 'SOLID', color: rgb('#fb923c') }];
    ca.appendChild(dot);
    dot.resize(8, 8);
    dot.x = 352; dot.y = 74;
    out.home.push('unread dot 8x8 at 352,74 on the bell (#fb923c, the urgency token)');
  }

  // 2. Today's plan: counter, 4 pt bar, per-row icon/time/status
  const planCard = rectAt(28, 164, 334);
  if (planCard) { if (APPLY) planCard.resize(CARD_W, 128); setPos(planCard, CARD_LEFT, 168, sb); }
  const planTitle = byText(/^Today's plan$/);
  if (planTitle) { if (APPLY) planTitle.resize(200, 18); setPos(planTitle, 40, 184, sb); }
  if (APPLY && !ca.findOne(n => n.name === 'Plan progress count')) {
    freshText('1 of 3 done', { name: 'Plan progress count', x: 250, y: 186, w: 92, size: 12, color: '#cbd5e1', align: 'RIGHT' });
    freshRect({ name: 'Plan progress track', x: 40, y: 208, w: 302, h: 4, color: '#263149', radius: 2 });
    freshRect({ name: 'Plan progress fill', x: 40, y: 208, w: 100, h: 4, color: '#0a84ff', radius: 2 });
    out.home.push('Today\'s plan: "1 of 3 done" counter + 4 pt bar (100 of 302 = 1 of 3) at y 208');
  }
  const planRows = [
    { re: /^Data Structures - Trees$/, label: 'Data Structures - Trees', y: 224, icon: '#0071e3', time: '~25 min', done: true },
    { re: /^Chemistry - Flashcards$/, label: 'Chemistry - Flashcards', y: 248, icon: '#f43f5e', time: '~15 min', done: false },
    { re: /^Maths - Quiz 2$/, label: 'Maths - Quiz 2', y: 272, icon: '#f59e0b', time: '~10 min', done: false }
  ];
  for (const row of planRows) {
    const t = byText(row.re);
    if (t) { if (APPLY) t.resize(196, 16); setPos(t, 64, row.y + 3, sb); }
    if (!APPLY) continue;
    if (ca.findOne(n => n.name === 'Plan icon · ' + row.label)) continue;
    freshRect({ name: 'Plan icon · ' + row.label, x: 40, y: row.y + 4, w: 16, h: 16, color: row.icon, radius: 4 });
    freshText(row.time, { name: 'Plan time · ' + row.label, x: 262, y: row.y + 4, w: 56, size: 12, color: '#94a3b8', align: 'RIGHT' });
    freshRect({ name: 'Plan status · ' + row.label, x: 330, y: row.y + 3, w: 18, h: 18, color: row.done ? '#0a84ff' : null, stroke: row.done ? null : '#475569', strokeWeight: 1.5, radius: 5 });
    if (row.done) {
      try {
        const tick = figma.createNodeFromSvg('<svg xmlns="http://www.w3.org/2000/svg" width="12" height="12" viewBox="0 0 12 12"><path d="M2 6.2 L4.8 9 L10 3.2" fill="none" stroke="#ffffff" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"/></svg>');
        tick.name = 'Check · ' + row.label;
        ca.appendChild(tick);
        tick.x = 333; tick.y = row.y + 6;
      } catch (e) { out.problems.push('tick svg: ' + e.message); }
    }
  }
  out.home.push("Today's plan rows: 16 pt subject icon, duration, 18 pt status box, row 1 checked");
  if (APPLY) {
    for (const b of ca.children.filter(n => n.type === 'RECTANGLE' && n.absoluteBoundingBox && rel(n).w === 8 && rel(n).h === 8 && rel(n).x === 44).slice()) b.remove();
  }


  // 3. tiles: equal 165 pt, icon + duration, orange one stays the only accent (single primary CTA)
  const tile1 = rectAt(28, 300, 160), tile2 = rectAt(200, 300, 162);
  if (tile1 && APPLY) tile1.resize(165, 64);
  if (tile2 && APPLY) tile2.resize(165, 64);
  if (tile1) setPos(tile1, CARD_LEFT, 304, sb);
  if (tile2) setPos(tile2, 201, 304, sb);
  const due = byText(/^18 cards due$/), quiz = byText(/^2 quizzes$/);
  if (due) { if (APPLY) due.resize(105, 18); setPos(due, 68, 310, sb); }
  if (quiz) { if (APPLY) quiz.resize(105, 18); setPos(quiz, 245, 310, sb); }
  if (APPLY) {
    if (!ca.findOne(n => n.name === 'Tile icon · cards')) {
      const svg = '<svg xmlns="http://www.w3.org/2000/svg" width="20" height="20" viewBox="0 0 20 20"><rect x="2.5" y="3" width="15" height="10" rx="2" fill="none" stroke="#0b1220" stroke-width="1.6"/><rect x="5" y="15" width="10" height="2" rx="1" fill="#0b1220"/></svg>';
      const ic = figma.createNodeFromSvg(svg); ic.name = 'Tile icon · cards'; ca.appendChild(ic); ic.x = 40; ic.y = 312;
      freshText('~6 min', { name: 'Tile subtext · cards', x: 68, y: 332, w: 117, size: 12, color: '#0b1220', opacity: 0.75 });
    }
    if (!ca.findOne(n => n.name === 'Tile icon · quizzes')) {
      const svg = '<svg xmlns="http://www.w3.org/2000/svg" width="20" height="20" viewBox="0 0 20 20"><rect x="3" y="3" width="14" height="14" rx="3" fill="none" stroke="#0a84ff" stroke-width="1.6"/><path d="M6.5 10.2 L9 12.6 L13.6 7.6" fill="none" stroke="#0a84ff" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round"/></svg>';
      const ic = figma.createNodeFromSvg(svg); ic.name = 'Tile icon · quizzes'; ca.appendChild(ic); ic.x = 217; ic.y = 312;
      freshText('~20 min', { name: 'Tile subtext · quizzes', x: 245, y: 332, w: 121, size: 12, color: '#cbd5e1' });
    }
  }

  // 4. quick actions: 326 -> 342 span, same edges as the cards above
  const qaLabel = byText(/^Quick actions$/);
  if (qaLabel) setPos(qaLabel, CARD_LEFT, 384, sb);
  const qa = [
    { card: [28, 404], icon: [44, 420], frame: [49, 425], label: /^Upload$/, cx: 40, fx: 45, cy: 408, iy: 424, fy: 429, ly: 460 },
    { card: [196, 404], icon: [212, 420], frame: [217, 425], label: /^Summarise$/, cx: 217, fx: 222, cy: 408, iy: 424, fy: 429, ly: 460 },
    { card: [28, 496], icon: [44, 512], frame: [49, 517], label: /^Quiz$/, cx: 40, fx: 45, cy: 496, iy: 512, fy: 521, ly: 552 },
    { card: [196, 496], icon: [212, 512], frame: [217, 517], label: /^Plan$/, cx: 217, fx: 222, cy: 496, iy: 512, fy: 521, ly: 552 }
  ];
  for (const q of qa) {
    const card = rectAt(q.card[0], q.card[1], 158);
    if (card) { if (APPLY) card.resize(165, 80); setPos(card, q.cx - 16, q.cy, sb); }
    const ic = rectAt(q.icon[0], q.icon[1], 28);
    if (ic) setPos(ic, q.cx, q.iy, sb);
    const fr = ca.children.find(n => n.type === 'FRAME' && n.absoluteBoundingBox && rel(n).x === q.frame[0] && rel(n).y === q.frame[1]);
    if (fr) setPos(fr, q.fx, q.fy, sb);
    const lb = ca.children.find(n => n.type === 'TEXT' && q.label.test((n.characters || '').trim()));
    if (lb) { if (APPLY) lb.resize(133, 18); setPos(lb, q.cx, q.ly, sb); }
  }
  out.home.push('quick grid 158 wide at 28/196 -> 165 wide at 24/201 (span 326 -> 342, matching the cards above)');

  // 5. Continue card resumes the unfinished session
  const cont = ca.children.find(n => n.name === 'Continue card');
  if (cont) { if (APPLY) cont.resize(CARD_W, 88); setPos(cont, CARD_LEFT, 592, sb); }
  const overline = byText(/^CONTINUE$/), ctitle = byText(/^Flashcards · Trees & Graphs$/), cdetail = byText(/^18 cards due · about 6 min$/);
  if (overline) setPos(overline, 40, 604, sb);
  if (ctitle) { if (APPLY) ctitle.resize(270, 20); setPos(ctitle, 40, 622, sb); }
  if (cdetail) {
    if (APPLY) { cdetail.characters = 'Resume · 4 of 12 cards · 4 min left'; cdetail.resize(250, 16); }
    setPos(cdetail, 40, 644, sb);
    out.home.push('Continue detail "18 cards due · about 6 min" -> "Resume · 4 of 12 cards · 4 min left" (no duplicate of the tile)');
  }
  const chev = ca.children.find(n => n.name === 'Continue chevron');
  if (chev) setPos(chev, 334, 622, sb);
  if (APPLY && !ca.findOne(n => n.name === 'Continue progress track')) {
    freshRect({ name: 'Continue progress track', x: 40, y: 668, w: 200, h: 4, color: '#263149', radius: 2 });
    freshRect({ name: 'Continue progress fill', x: 40, y: 668, w: 66, h: 4, color: '#0a84ff', radius: 2 });
    out.home.push('Continue card: 76 -> 88 tall with a 4 pt resume bar (4 of 12 cards)');
  }
  const clear = ca.children.find(n => /Bottom scroll clearance/.test(n.name));
  if (clear) setPos(clear, 0, 680, sb);

  // ---- verification
  const cards = ca.children.filter(n => (n.type === 'RECTANGLE' || n.type === 'FRAME') && n.absoluteBoundingBox &&
    rel(n).w >= 150 && rel(n).h >= 40 && rel(n).y > 150 && rel(n).y < 740 && !/hit area/i.test(n.name))
    .map(n => rel(n)).sort((a, b) => a.y - b.y);
  const edges = {};
  for (const c of cards) { const k = c.x + '..' + (c.x + c.w); edges[k] = (edges[k] || 0) + 1; }
  out.verified.push('Home card edges: ' + JSON.stringify(edges));
  const full = cards.filter(c => c.w >= 300);
  for (let i = 1; i < full.length; i++) {
    if (full[i].y < full[i - 1].y + full[i - 1].h - 1) out.problems.push('overlap ' + JSON.stringify(full[i - 1]) + ' vs ' + JSON.stringify(full[i]));
  }
  const bellHit = ca.children.find(n => n.name === 'Hit area · Bell');
  out.verified.push('header centres: pill ' + (pill ? rel(pill).y + rel(pill).h / 2 : '?') + ', bell ' + (bellHit ? rel(bellHit).y + rel(bellHit).h / 2 : '?') +
    ', unread dot ' + (ca.findOne(n => n.name === 'Unread dot') ? 'present' : 'missing'));
  for (const t of ca.findAll(n => n.type === 'TEXT' && n.fontSize && n.fontSize < 12)) {
    if (!NAV_LABELS.test((t.characters || '').trim())) out.problems.push('sub-12 text left: "' + t.characters.trim() + '" ' + t.fontSize);
  }
  out.verified.push('Home full-width cards end at ' + Math.max.apply(null, cards.filter(c => c.w >= 300 && c.x === 24).map(c => c.y + c.h)) + ' (nav top 742, clearance frame excluded)');
}
return out;

  out.home.push('tiles 160/162 -> 165/165 at 24 and 201, each with a 20 pt icon and a duration subtext');
