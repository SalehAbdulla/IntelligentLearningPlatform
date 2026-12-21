// figma-skipnext.js - put Skip and Next on one baseline, and move Dark 03's stray target back to its button.
//
//   node tools/figma-cli.js script uzTHnydXGeZSmImS5k2cLv tools/figma-skipnext.js "skip/next alignment"
//
// Measured: on Dark 03 the Skip label's centre is 793 while Next's is 795 - a 2 px step that reads as
// "not aligned" even though both boxes are 21 px tall. Every other screen is already on 795. The rule
// applied here: both labels share the footer pill's vertical centre, and each label's hit area shares it.
//
// Dark 03 also carries a "Hit area · Next" at y 3..47, x 33..77 - over the status bar, 700 px from the
// button it belongs to. It is moved onto the pill it names.
const APPLY = true;
const out = [];

for (const cfg of [{ page: '83:2', sec: '524:2', re: /^DARK_(0[2-4])/, label: 'Dark' },
                   { page: '1:4', sec: '212:2', re: /^(0[2-4])[a-z]?_/, label: 'Light' }]) {
  const page = await figma.getNodeByIdAsync(cfg.page);
  await figma.setCurrentPageAsync(page);
  const sec = await figma.getNodeByIdAsync(cfg.sec);
  for (const s of sec.children) {
    if (s.type !== 'FRAME' || !cfg.re.test(s.name)) continue;
    const sb = s.absoluteBoundingBox;

    // the footer pill: any 90-130 x 40-60 box in the bottom band, at any depth
    const pill = s.findAll(n => (n.type === 'RECTANGLE' || n.type === 'FRAME') && n.absoluteBoundingBox &&
      n.absoluteBoundingBox.width >= 90 && n.absoluteBoundingBox.width <= 130 &&
      n.absoluteBoundingBox.height >= 40 && n.absoluteBoundingBox.height <= 60 &&
      (n.absoluteBoundingBox.y - sb.y) > 700).sort((a, b) => b.width - a.width)[0];
    if (!pill) { out.push(cfg.label + ' ' + s.name.slice(0, 12) + ': no pill, skipped'); continue; }
    const target = pill.absoluteBoundingBox.y + pill.height / 2;

    let moved = 0;
    for (const t of s.findAll(n => n.type === 'TEXT' && /^(Skip|Next)$/.test(n.characters.trim()))) {
      const want = Math.round(target - t.height / 2);
      if (Math.abs(t.y - want) <= 0.6) continue;
      const before = Math.round(t.y);
      if (APPLY) t.y = want;
      out.push(cfg.label + ' ' + s.name.slice(0, 12) + ' "' + t.characters.trim() + '" ' + before + ' -> ' + want + ' (centre ' + Math.round(target) + ')');
      moved++;
    }

    // a label's hit area should share the same centre
    for (const h of s.findAll(n => n.name === 'Hit area · Skip')) {
      const want = Math.round(target - h.height / 2);
      if (Math.abs(h.y - want) <= 0.6) continue;
      const before = Math.round(h.y);
      if (APPLY) h.y = want;
      out.push(cfg.label + ' ' + s.name.slice(0, 12) + ' "Hit area · Skip" ' + before + ' -> ' + want);
      moved++;
    }

    // the stray Next target in the status bar
    for (const h of s.findAll(n => n.name === 'Hit area · Next')) {
      const hb = h.absoluteBoundingBox;
      const y = hb.y - sb.y;
      if (y > 600) continue;                        // already in the footer
      const wantX = Math.round(pill.absoluteBoundingBox.x + pill.width / 2 - h.width / 2 - sb.x);
      const wantY = Math.round(target - h.height / 2 - sb.y);
      if (APPLY) { h.x = wantX; h.y = wantY; }
      out.push(cfg.label + ' ' + s.name.slice(0, 12) + ' "Hit area · Next" moved from y' + Math.round(y) + ' to y' + wantY + ', x' + wantX + ' (was over the status bar)');
      moved++;
    }
    if (!moved) out.push(cfg.label + ' ' + s.name.slice(0, 12) + ': already aligned');
  }
}
return out;
