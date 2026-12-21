// figma-organise-blocks.js - rebuild the feature-block board on both screen pages.
//
//   node tools/figma-cli.js script uzTHnydXGeZSmImS5k2cLv tools/figma-organise-blocks.js "rebuild blocks"
//
// THIS IS THE RESTORE SCRIPT. The review lane created by tools/figma-review-lane.js pulls one member's
// frames out of these blocks so they can be reviewed in one place; running this puts every screen back
// into its feature block, in screen-number order, 12 columns at a 430 px pitch, and rebuilds the GROUP
// labels. It is safe to run repeatedly and it refuses to touch frames that do not match DARK_NN_ / NN_
// (a colleague's state frames live loose on the canvas and must stay where she put them).
const GROUPS = [
  { id: 'F01', label: 'F01 · Auth, onboarding, profile & settings', lo: 1, hi: 23 },
  { id: 'F02', label: 'F02 · Courses, upload & library', lo: 24, hi: 34 },
  { id: 'F03', label: 'F03 / F04 · Summaries & flashcards', lo: 35, hi: 50 },
  { id: 'F05', label: 'F05 · Quizzes', lo: 51, hi: 59 },
  { id: 'F06', label: 'F06 / F07 · Study plan & progress', lo: 60, hi: 72 },
  { id: 'F15', label: 'F15 · AI study coach (advanced)', lo: 73, hi: 80 },
  { id: 'F08', label: 'F08 / F09 / F10 · Folders, groups & bookmarks', lo: 81, hi: 98 },
  { id: 'F11', label: 'F11 · Tutor studio', lo: 99, hi: 108 },
  { id: 'F12', label: 'F12 · Admin & moderation', lo: 109, hi: 117 },
  { id: 'F13', label: 'F13 · Plans, checkout & subscription', lo: 118, hi: 127 },
  { id: 'F13b', label: 'F13 · Add-ons, trial & management', lo: 155, hi: 179 },
  { id: 'F14', label: 'F14 · Notifications, search & system states', lo: 128, hi: 141 },
  { id: 'F16', label: 'F16 / F17 · Moderated chat & recall space', lo: 142, hi: 154 },
  { id: 'NEW', label: 'Added after marker feedback · settings sheets, moderation, recall & patterns', lo: 180, hi: 999 },
];
const COLS = 12;
const PITCH_X = 430;
const GUTTER = 40;
const LABEL_H = 64;
const GROUP_GAP = 130;

function numOf(name) {
  const m = name.replace(/^DARK_/, '').match(/^(\d+)([a-z]*)/);
  if (!m) return null;
  return { n: parseInt(m[1], 10), s: m[2] || '' };
}

const configs = [
  { page: '83:2', sec: '524:2', prefix: 'DARK_' },
  { page: '1:4', sec: '212:2', prefix: '' },
];
const out = { pages: [] };

for (const cfg of configs) {
  const page = await figma.getNodeByIdAsync(cfg.page);
  await figma.setCurrentPageAsync(page);
  const sec = await figma.getNodeByIdAsync(cfg.sec);

  // only own the frames that follow the naming convention; anything else is someone's work in
  // progress on the canvas and must be left exactly where they put it.
  const NAMED = cfg.prefix === 'DARK_' ? /^DARK_\d{2,3}/ : /^\d{2,3}_/;
  for (const f of page.children.filter(n => n.type === 'FRAME' && NAMED.test(n.name))) sec.appendChild(f);
  const skipped = page.children.filter(n => n.type === 'FRAME' && !NAMED.test(n.name)).length;

  const screens = sec.children.filter(n => n.type === 'FRAME');
  const buckets = {};
  for (const s of screens) {
    const p = numOf(s.name);
    if (!p) continue;
    const g = GROUPS.find(x => p.n >= x.lo && p.n <= x.hi);
    if (!g) continue;
    (buckets[g.id] = buckets[g.id] || []).push({ s, n: p.n, suffix: p.s });
  }

  let y = 0;
  let moved = 0;
  const problems = [];
  const groupInfo = [];

  for (const g of GROUPS) {
    const items = buckets[g.id];
    if (!items || !items.length) continue;
    items.sort((a, b) => (a.n - b.n) || a.suffix.localeCompare(b.suffix));

    const title = 'GROUP ' + g.id;
    let label = sec.children.find(n => n.type === 'TEXT' && n.name === title);
    if (!label) {
      await figma.loadFontAsync({ family: 'Inter', style: 'Semi Bold' });
      label = figma.createText();
      label.name = title;
      label.fontName = { family: 'Inter', style: 'Semi Bold' };
      label.fontSize = 26;
      label.fills = [{ type: 'SOLID', color: { r: 0.796, g: 0.835, b: 0.882 } }];
      label.textAutoResize = 'NONE';
      sec.appendChild(label);
    }
    sec.insertChild(0, label);
    label.characters = g.label + '   ·   ' + items.length + ' screens';
    label.resize(1400, 34);
    label.x = 0;
    label.y = y;
    y += LABEL_H;

    // wide frames (the legend board) get a row to themselves; phones go in the 12-column grid
    const wide = items.filter(x => x.s.width > 500);
    const phones = items.filter(x => x.s.width <= 500);
    for (const w of wide) {
      try { w.s.x = 0; w.s.y = y; moved++; }
      catch (e) { problems.push(w.s.name.slice(0, 26) + ': ' + e.message); }
      y += w.s.height + GUTTER;
    }
    for (let i = 0; i < phones.length; i += COLS) {
      const row = phones.slice(i, i + COLS);
      let rowH = 0;
      for (let c = 0; c < row.length; c++) {
        const f = row[c].s;
        try { f.x = c * PITCH_X; f.y = y; moved++; }
        catch (e) { problems.push(f.name.slice(0, 26) + ': ' + e.message); }
        rowH = Math.max(rowH, f.height);
      }
      y += rowH + GUTTER;
    }
    y += GROUP_GAP;
    groupInfo.push(g.id + ':' + items.length);
  }

  let maxR = 0, maxB = 0;
  for (const c of sec.children) {
    const b = c.absoluteBoundingBox;
    if (!b) continue;
    maxR = Math.max(maxR, b.x + b.width - sec.absoluteBoundingBox.x);
    maxB = Math.max(maxB, b.y + b.height - sec.absoluteBoundingBox.y);
  }
  sec.resizeWithoutConstraints(Math.ceil(maxR + 100), Math.ceil(maxB + 100));

  out.pages.push({
    page: page.name,
    moved,
    groups: groupInfo.join(' '),
    section: Math.round(sec.width) + 'x' + Math.round(sec.height),
    looseNow: page.children.filter(n => n.type === 'FRAME').length,
    leftAlone: skipped,
    problems: problems.slice(0, 5),
  });
}
return out;
