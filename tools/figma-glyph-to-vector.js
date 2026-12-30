// figma-glyph-to-vector.js - replace glyph characters set as text with real vectors.
//
//   node tools/figma-cli.js script uzTHnydXGeZSmImS5k2cLv tools/figma-glyph-to-vector.js "glyphs"
//
// §3.3 of the plan makes a glyph icon a definition-of-done failure, and §2 calls it the single biggest
// visual problem: a marker playing the prototype sees `›`, `✓` and `⚙` rendered as characters, which makes
// carefully-drawn screens read as wireframes. Each glyph becomes a 24-unit SVG (SF-Symbol geometry, 2 px
// stroke, round caps) created with createNodeFromSvg, coloured with the text's own fill, centred on the
// glyph's box, carrying any reaction the glyph had, and only then is the text removed.
//
// Runs in two passes so a mistake cannot touch 171 nodes: set LIMIT to 3 and inspect the returned report.
// Idempotent by construction - once the text is gone the glyph is gone.
const PAGE = 'dark';   // 'dark' | 'light'
const LIMIT = 999;     // set to 3 to prove the mechanism before any sweep
const APPLY = false;   // dry run by default: the 13 Nov 2026 sweeps already ran

const G = {
  '›': { name: 'chevron-right', svg: (c) => `<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24"><path d="M9 5 L16 12 L9 19" fill="none" stroke="${c}" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/></svg>` },
  '←': { name: 'chevron-left', svg: (c) => `<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24"><path d="M15 5 L8 12 L15 19" fill="none" stroke="${c}" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/></svg>` },
  '✓': { name: 'check', svg: (c) => `<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24"><path d="M5 12.5 L10 17.5 L19 7" fill="none" stroke="${c}" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/></svg>` },
  '✔': { name: 'check-bold', svg: (c) => `<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24"><path d="M5 12.5 L10 17.5 L19 7" fill="none" stroke="${c}" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round"/></svg>` },
  '✕': { name: 'xmark', svg: (c) => `<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24"><path d="M6 6 L18 18 M18 6 L6 18" fill="none" stroke="${c}" stroke-width="2" stroke-linecap="round"/></svg>` },
  '×': { name: 'xmark', svg: (c) => `<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24"><path d="M6 6 L18 18 M18 6 L6 18" fill="none" stroke="${c}" stroke-width="2" stroke-linecap="round"/></svg>` },
  '⋮': { name: 'ellipsis-vertical', svg: (c) => `<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24"><circle cx="12" cy="5.5" r="1.7" fill="${c}"/><circle cx="12" cy="12" r="1.7" fill="${c}"/><circle cx="12" cy="18.5" r="1.7" fill="${c}"/></svg>` },
  '−': { name: 'minus', svg: (c) => `<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24"><path d="M6 12 H18" fill="none" stroke="${c}" stroke-width="2" stroke-linecap="round"/></svg>` },
  '≡': { name: 'line-3-horizontal', svg: (c) => `<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24"><path d="M4 8 H20 M4 12 H20 M4 16 H20" fill="none" stroke="${c}" stroke-width="2" stroke-linecap="round"/></svg>` },
  '↑': { name: 'arrow-up', svg: (c) => `<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24"><path d="M12 19 V5 M6 11 L12 5 L18 11" fill="none" stroke="${c}" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/></svg>` },
  '↗': { name: 'arrow-up-right', svg: (c) => `<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24"><path d="M7 17 L17 7 M9 7 H17 V15" fill="none" stroke="${c}" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/></svg>` },
  '⤓': { name: 'download', svg: (c) => `<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24"><path d="M12 4 V15 M7 10.5 L12 15.5 L17 10.5 M5 19 H19" fill="none" stroke="${c}" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/></svg>` },
  '⚙': { name: 'gear', svg: (c) => `<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24"><circle cx="12" cy="12" r="3.2" fill="none" stroke="${c}" stroke-width="1.9"/><path d="M12 3.3 V6.2 M12 17.8 V20.7 M3.3 12 H6.2 M17.8 12 H20.7 M5.9 5.9 L7.9 7.9 M16.1 16.1 L18.1 18.1 M18.1 5.9 L16.1 7.9 M7.9 16.1 L5.9 18.1" fill="none" stroke="${c}" stroke-width="1.9" stroke-linecap="round"/></svg>` },
  // a standalone '+' in a 40x24 or 60x31 box is an icon button, not a label; "+ New folder" is a label
  // and is left alone, because its '+' is typography
  '+': { name: 'plus', svg: (c) => `<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24"><path d="M12 5 V19 M5 12 H19" fill="none" stroke="${c}" stroke-width="2" stroke-linecap="round"/></svg>` },
};

const hexOf = c => '#' + [c.r, c.g, c.b].map(v => Math.round(v * 255).toString(16).padStart(2, '0')).join('');
const cfg = PAGE === 'dark'
  ? { page: '83:2', sec: '524:2', re: /^DARK_\d{2,3}/ }
  : { page: '1:4', sec: '212:2', re: /^\d{2,3}[a-z]?_/ };

const page = await figma.getNodeByIdAsync(cfg.page);
await figma.setCurrentPageAsync(page);
const sec = await figma.getNodeByIdAsync(cfg.sec);
const screens = sec.children.filter(n => n.type === 'FRAME' && cfg.re.test(n.name));

const report = { page: PAGE, limit: LIMIT, replaced: 0, skipped: 0, remaining: 0, byGlyph: {}, done: [], notes: [] };
const after = [];

outer:
for (const s of screens) {
  for (const t of s.findAll(n => n.type === 'TEXT')) {
    const ch = t.characters.trim();
    const spec = G[ch];
    if (!spec) continue;
    report.remaining++;
    if (report.replaced >= LIMIT) continue;
    if (!APPLY) { report.replaced++; report.done.push('WOULD ' + s.name.slice(0, 18) + ' ' + ch); continue; }
    const parent = t.parent;
    if (parent.layoutMode && parent.layoutMode !== 'NONE') { report.skipped++; report.notes.push('auto-layout ' + s.name.slice(0, 16)); continue; }
    const f = (t.fills || []).find(x => x.type === 'SOLID');
    const colour = f ? hexOf(f.color) : '#94a3b8';
    const b = t.absoluteBoundingBox;
    const rel = parent.absoluteBoundingBox;
    if (!b || !rel) { report.skipped++; continue; }
    const size = Math.max(12, Math.min(24, Math.round(b.height)));
    let node;
    try {
      node = figma.createNodeFromSvg(spec.svg(colour));
    } catch (e) { report.skipped++; report.notes.push('svg failed: ' + e.message); continue; }
    node.name = 'Icon · ' + spec.name;
    parent.appendChild(node);
    node.resize(size, size);
    node.x = Math.round(b.x - rel.x + (b.width - size) / 2);
    node.y = Math.round(b.y - rel.y + (b.height - size) / 2);
    // A glyph that carried a hotspot must never be deleted without its reaction landing on the icon.
    // If the copy fails, remove the icon and leave the text exactly as it was: a missing icon is a
    // cosmetic fault, a lost hotspot is a broken flow.
    if (t.reactions && t.reactions.length) {
      try {
        node.reactions = JSON.parse(JSON.stringify(t.reactions));
      } catch (e) {
        node.remove();
        report.skipped++;
        report.notes.push('kept text, reaction would not copy: ' + t.id);
        continue;
      }
    }
    const idx = parent.children.indexOf(t);
    if (idx >= 0) parent.insertChild(idx, node);
    t.remove();
    report.replaced++;
    report.byGlyph[ch] = (report.byGlyph[ch] || 0) + 1;
    if (report.done.length < 12) report.done.push(s.name.slice(0, 20) + ' ' + ch + ' -> ' + spec.name + ' ' + size + 'px ' + colour);
  }
}

// verify what actually landed, independently of the loop's own bookkeeping
for (const s of screens.slice(0, 40)) {
  const made = s.findAll(n => n.type === 'FRAME' && /^Icon · /.test(n.name));
  if (made.length) after.push(s.name.slice(0, 20) + ' icons=' + made.length + ' vectorChildren=' + made.reduce((a, n) => a + n.findAll(x => x.type === 'VECTOR').length, 0));
}
report.verify = after.slice(0, 10);
return report;
