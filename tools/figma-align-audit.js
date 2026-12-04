// figma-align-audit.js - read-only alignment QA across every screen, in three classes that can be
// measured without guessing at ink:
//
//   A. label not centred in its container   - a TEXT whose box sits inside a sibling RECTANGLE/FRAME but
//      whose centre is more than 2 px from that container's centre (horizontal or vertical)
//   B. icon not centred in its tile         - an icon frame whose centre is off its container's centre
//   C. text collides with text              - two TEXT boxes overlapping by more than 2 px on both axes
//   D. auto-width text outside the margin   - only where textAutoResize gives true ink bounds
//
//   node tools/figma-cli.js script uzTHnydXGeZSmImS5k2cLv tools/figma-align-audit.js "align audit"
const TOL = 2;

const out = { totals: {}, screens: [] };
const bump = (k) => { out.totals[k] = (out.totals[k] || 0) + 1; };

for (const cfg of [{ page: '83:2', sec: '524:2', re: /^DARK_\d{2,3}/, label: 'Dark' },
                   { page: '1:4', sec: '212:2', re: /^\d{2,3}[a-z]?_/, label: 'Light' }]) {
  const page = await figma.getNodeByIdAsync(cfg.page);
  await figma.setCurrentPageAsync(page);
  const sec = await figma.getNodeByIdAsync(cfg.sec);

  for (const s of sec.children) {
    if (s.type !== 'FRAME' || !cfg.re.test(s.name)) continue;
    const sb = s.absoluteBoundingBox;
    if (!sb) continue;
    const author = (s.name.match(/_(Saleh|Tasbeeh|Shahad|Fatema|Mohammed)_/i) || [, 'unknown'])[1];
    const kids = s.children.filter(c => c.absoluteBoundingBox);
    // only filled shapes count as pills/buttons, and only when they hold a single label: a row with a
    // left label and a right value is correct two-column layout, not an off-centre label
    const filled = kids.filter(c => (c.type === 'RECTANGLE' || c.type === 'FRAME') && c.absoluteBoundingBox &&
      c.absoluteBoundingBox.width > 20 && c.absoluteBoundingBox.height > 16 &&
      (c.fills || []).some(f => f.type === 'SOLID' && f.visible !== false && (f.opacity === undefined || f.opacity > 0.5)));
    const rects = filled;
    const textsInside = (rb) => texts.filter(t => {
      const b = t.absoluteBoundingBox;
      return b.x >= rb.x - 2 && b.x + b.width <= rb.x + rb.width + 2 && b.y >= rb.y - 2 && b.y + b.height <= rb.y + rb.height + 2;
    }).length;
    const texts = kids.filter(c => c.type === 'TEXT');

    const counts = { A: 0, B: 0, C: 0, D: 0 };
    const samples = [];

    // A / B - contained label or icon, off centre
    const subjects = kids.filter(c => c.type === 'TEXT' || (c.type === 'FRAME' && /^Icon · |^Tab icon/.test(c.name)));
    for (const c of subjects) {
      const cb = c.absoluteBoundingBox;
      const box = rects.filter(r => {
        const rb = r.absoluteBoundingBox;
        return rb.x - 2 <= cb.x && cb.x + cb.width <= rb.x + rb.width + 2 &&
               rb.y - 2 <= cb.y && cb.y + cb.height <= rb.y + rb.height + 2 &&
               (rb.width > cb.width + 4 || rb.height > cb.height + 4);
      }).sort((a, b) => a.absoluteBoundingBox.width * a.absoluteBoundingBox.height - b.absoluteBoundingBox.width * b.absoluteBoundingBox.height)[0];
      if (!box) continue;
      const rb = box.absoluteBoundingBox;
      // A container only counts as a pill/badge if it hugs the label: tight vertically, and the label
      // occupies most of its width. A card holding a title top-left is CORRECT, not off-centre, and the
      // first version of this audit called 2 034 of those a defect.
      const pillLike = rb.height <= cb.height + 30 && (cb.width / rb.width) >= 0.45 && textsInside(rb) === 1;
      if (!pillLike) continue;
      const dx = Math.round((cb.x + cb.width / 2) - (rb.x + rb.width / 2));
      const dy = Math.round((cb.y + cb.height / 2) - (rb.y + rb.height / 2));
      const key = c.type === 'TEXT' ? 'A' : 'B';
      if (Math.abs(dx) > TOL || Math.abs(dy) > TOL) {
        counts[key]++;
        if (samples.length < 6) samples.push(key + ' ' + (c.type === 'TEXT' ? '"' + c.characters.replace(/\n/g, ' ').slice(0, 14) + '"' : c.name.slice(0, 14)) + ' off by dx' + dx + ' dy' + dy + ' in ' + Math.round(rb.width) + 'x' + Math.round(rb.height));
      }
    }

    // C - text on text
    for (let i = 0; i < texts.length; i++) {
      for (let j = i + 1; j < texts.length; j++) {
        const a = texts[i].absoluteBoundingBox, b = texts[j].absoluteBoundingBox;
        const ox = Math.min(a.x + a.width, b.x + b.width) - Math.max(a.x, b.x);
        const oy = Math.min(a.y + a.height, b.y + b.height) - Math.max(a.y, b.y);
        if (ox > 2 && oy > 2) {
          counts.C++;
          if (samples.length < 6) samples.push('C "' + texts[i].characters.slice(0, 12) + '" overlaps "' + texts[j].characters.slice(0, 12) + '" ' + Math.round(ox) + 'x' + Math.round(oy));
        }
      }
    }

    // D - ink outside the margin, only where the box is the ink
    for (const t of texts) {
      if (t.textAutoResize !== 'WIDTH_AND_HEIGHT') continue;
      const b = t.absoluteBoundingBox;
      if (b.x - sb.x < 15.5 || b.x + b.width - sb.x > 374.5) {
        counts.D++;
        if (samples.length < 6) samples.push('D "' + t.characters.slice(0, 14) + '" ' + Math.round(b.x - sb.x) + '..' + Math.round(b.x + b.width - sb.x));
      }
    }

    const total = counts.A + counts.B + counts.C + counts.D;
    if (total) {
      for (const k of ['A', 'B', 'C', 'D']) for (let n = 0; n < counts[k]; n++) bump(k);
      out.screens.push({ theme: cfg.label, author, name: s.name.replace(/^DARK_/, '').slice(0, 34), total, counts, samples: samples.slice(0, 4) });
    }
  }
}

out.screens.sort((a, b) => b.total - a.total);
out.byAuthor = {};
for (const s of out.screens) out.byAuthor[s.author] = (out.byAuthor[s.author] || 0) + s.total;
out.screens = out.screens.slice(0, 25);
return out;
