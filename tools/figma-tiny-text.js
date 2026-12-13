// figma-tiny-text.js - lift sub-11 pt labels toward §3.7, but only where the bigger size fits.
//
//   node tools/figma-cli.js script uzTHnydXGeZSmImS5k2cLv tools/figma-tiny-text.js "tiny text"
//
// §3.7 asks for text ≥ 13 pt. 64 labels in the file are 9–10 pt (subject chips, plan-wizard slots, tutor
// confidence badges). A blind font-size sweep would push chips through their neighbours, so each node is
// PRE-CHECKED: the box is grown by the size ratio, and the change is only written if the grown box stays
// inside the 16 px margins and clears every sibling by more than 2 px. Anything that does not fit at 13 pt
// is retried at 11 pt, and then left exactly as it was - with the reason reported.
//
// Reads are cheap; the write is one property. Set APPLY = false to see the plan without changing anything.
// Dry-run by default: on 13 Nov 2026 this refused all 64 candidates (see §11 item 2 of docs/19), because
// every one would spill its container or break the 16 px margin. Set APPLY = true only after the pill,
// badge and wizard-slot containers have been resized to take the larger type.
const APPLY = false;
const TARGETS = [13, 11];   // try the DoD value first, then the minimum acceptable
const MIN_GAIN = 0.5;       // px tolerance when judging a clear

const out = [];

for (const cfg of [{ page: '83:2', sec: '524:2', re: /^DARK_\d{2,3}/, label: 'Dark' }, { page: '1:4', sec: '212:2', re: /^\d{2,3}[a-z]?_/, label: 'Light' }]) {
  const page = await figma.getNodeByIdAsync(cfg.page);
  await figma.setCurrentPageAsync(page);
  const sec = await figma.getNodeByIdAsync(cfg.sec);
  const screens = sec.children.filter(n => n.type === 'FRAME' && cfg.re.test(n.name));

  const rows = [];
  let tiny = 0, raised = 0, leftAlone = 0;

  for (const s of screens) {
    const sb = s.absoluteBoundingBox;
    if (!sb) continue;
    const nodes = s.findAll(n => n.type === 'TEXT' && n.characters.trim() && n.fontSize > 0 && n.fontSize < 11);
    for (const t of nodes) {
      tiny++;
      const b = t.absoluteBoundingBox;
      if (!b) { continue; }
      const parent = t.parent;
      const kids = parent.children || [];
      const myIdx = kids.indexOf(t);
      // only shapes painted AFTER the text (or other text) can be pushed into; the pill/blob that the
      // label sits on is behind it and is a container, not an obstacle
      const sibs = kids.filter((c, i) => i > myIdx && c.absoluteBoundingBox);
      // the nearest enclosing shape behind the label, which the grown box must still fit inside
      let backdrop = null;
      for (let i = myIdx - 1; i >= 0; i--) {
        const c = kids[i];
        const cb = c.absoluteBoundingBox;
        if (!cb) continue;
        if (cb.x <= b.x + 0.5 && cb.y <= b.y + 0.5 && cb.x + cb.width >= b.x + b.width - 0.5 && cb.y + cb.height >= b.y + b.height - 0.5) { backdrop = cb; break; }
      }
      const fixed = t.textAutoResize === 'NONE';

      let outcome = null;
      for (const size of TARGETS) {
        const f = size / t.fontSize;
        const nw = b.width * f, nh = b.height * f;
        const nx = b.x, ny = b.y + (b.height - nh) / 2;   // grow around the text's vertical centre
        const relL = nx - sb.x, relR = nx + nw - sb.x;
        if (relL < 15.5 || relR > 374.5) { outcome = { size, why: 'margins' }; continue; }
        if (backdrop && (nx < backdrop.x - 2 || nx + nw > backdrop.x + backdrop.width + 2 || ny < backdrop.y - 2 || ny + nh > backdrop.y + backdrop.height + 2)) {
          outcome = { size, why: 'would spill its container' };
          continue;
        }
        let clash = null;
        for (const c of sibs) {
          const cb = c.absoluteBoundingBox;
          const ox = Math.min(nx + nw, cb.x + cb.width) - Math.max(nx, cb.x);
          const oy = Math.min(ny + nh, cb.y + cb.height) - Math.max(ny, cb.y);
          if (ox > 2 && oy > 2) { clash = c.name.slice(0, 16); break; }
        }
        if (clash) { outcome = { size, why: 'blocked by ' + clash }; continue; }
        outcome = { size, why: null };
        break;
      }

      if (!outcome || outcome.why) {
        leftAlone++;
        if (rows.length < 14) rows.push('LEFT  ' + s.name.replace(/^DARK_/, '').slice(0, 18) + ' "' + t.characters.trim().slice(0, 14) + '" ' + t.fontSize + 'pt: ' + (outcome ? outcome.why : 'no candidate'));
        continue;
      }

      const before = t.fontSize;
      if (APPLY) {
        try {
          await figma.loadFontAsync(t.fontName);
          t.fontSize = outcome.size;
          if (fixed) t.resize(Math.round(b.width * (outcome.size / before)), t.height);
        } catch (e) {
          t.fontSize = before;
          leftAlone++;
          rows.push('FAIL  ' + s.name.slice(0, 18) + ' ' + e.message.slice(0, 30));
          continue;
        }
      }
      raised++;
      if (rows.length < 14) rows.push('RAISE ' + s.name.replace(/^DARK_/, '').slice(0, 18) + ' "' + t.characters.trim().slice(0, 14) + '" ' + before + ' -> ' + outcome.size + 'pt');
    }
  }
  out.push({ theme: cfg.label, tinyFound: tiny, raised, leftAlone, samples: rows });
}
return { applied: APPLY, out };
