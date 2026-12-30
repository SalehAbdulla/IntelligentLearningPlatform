// figma-moderation-note.js - the blue bar on "Moderation log" is a footnote, not a button.
//
//   node tools/figma-cli.js script uzTHnydXGeZSmImS5k2cLv tools/figma-moderation-note.js "moderation log footnote"
//
// READ BEFORE CHANGING THE LABEL. The screen `DARK_147_GroupChat_Moderation_Audit_Entry` (163:175) looks
// like it has a solid blue action button with no text. It does not:
//
//   RECTANGLE "Rectangle"                                  28,524 334x44  fill #0a84ff, no reactions
//   TEXT      "Append-only - nothing here can be rewritten" 46,537 300x15  Inter Regular 12, fill #0a84ff
//
// The footnote is painted the accent colour and sits inside an accent pill, so blue text on a blue bar is
// invisible and the bar reads as a blank CTA. Both the low-fidelity wireframe (352:2) and
// deliverables/.../SCREEN-DESCRIPTIONS.md screen 147 describe this element as the screen's footnote, not an
// action; the two-key-element legend lists "Footnote" and never a button. The header's download glyph
// (19x19 at 342,70) is the export affordance and carries no reaction, so there is no export destination in
// the file to wire a button to.
//
// So the fix is to restore the footnote the design documents: drop the accent pill (it has no reaction, so
// nothing is lost) and recolour + realign the text to the footnote treatment used elsewhere in the file -
// Inter Regular 12 at x 28, #cbd5e1 on dark (DARK_145's "Recorded in the audit log...") and #475569 on
// light (145's twin). The Light page's 147 twin (157:81) carries the identical fault with #0062cc.
//
// Idempotent: a screen whose note is already the footnote colour with no accent pill is reported, and the
// script fails loudly if the text is missing or the bar still paints the accent after the run.
const CFG = [
  { page: '83:2', frame: '163:175', accent: '#0a84ff', ink: '#cbd5e1', label: 'Dark 147', bg: '#0b1220' },
  { page: '1:4', frame: '157:81', accent: '#0062cc', ink: '#475569', label: 'Light 147', bg: '#f8fafc' }
];
const APPLY = true;
const MARGIN_X = 28;

const rgbOf = h => ({ r: parseInt(h.slice(1, 3), 16) / 255, g: parseInt(h.slice(3, 5), 16) / 255, b: parseInt(h.slice(5, 7), 16) / 255 });
const hexOf = c => '#' + [c.r, c.g, c.b].map(v => Math.round(v * 255).toString(16).padStart(2, '0')).join('');
const lum = h => {
  const c = [1, 3, 5].map(i => parseInt(h.slice(i, i + 2), 16) / 255)
    .map(v => (v <= 0.03928 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4)));
  return 0.2126 * c[0] + 0.7152 * c[1] + 0.0722 * c[2];
};
const contrast = (a, b) => { const l1 = lum(a), l2 = lum(b); return Math.round(((Math.max(l1, l2) + 0.05) / (Math.min(l1, l2) + 0.05)) * 100) / 100; };

const out = { fixed: [], verified: [], skipped: [], problems: [] };


for (const cfg of CFG) {
  const page = await figma.getNodeByIdAsync(cfg.page);
  await figma.setCurrentPageAsync(page);
  const s = await figma.getNodeByIdAsync(cfg.frame);
  if (!s) { out.problems.push(cfg.label + ' frame missing'); continue; }
  const sb = s.absoluteBoundingBox;

  const note = s.findAll(n => n.type === 'TEXT' && /^Append-only/i.test(n.characters || ''))[0];
  if (!note) { out.problems.push(cfg.label + ' footnote text not found'); continue; }
  const nb = note.absoluteBoundingBox;

  // the accent pill behind the note: accent fill, note-width, 40-52 tall, spanning the note's band, unwired
  const pills = s.children.filter(n => {
    if (n.type !== 'RECTANGLE' || (n.reactions || []).length) return false;
    const b = n.absoluteBoundingBox;
    if (!b || b.width < 300 || b.height < 40 || b.height > 52) return false;
    const f = (n.fills || []).find(x => x.type === 'SOLID' && x.color);
    if (!f || hexOf(f.color) !== cfg.accent) return false;
    return nb.y >= b.y - 2 && nb.y <= b.y + b.height;
  });

  for (const p of pills) {
    const size = Math.round(p.width) + 'x' + Math.round(p.height);
    if (!APPLY) { out.fixed.push(cfg.label + ' WOULD remove accent pill ' + size); continue; }
    try { p.remove(); out.fixed.push(cfg.label + ' removed accent pill ' + size + ' (it carried no reaction)'); }
    catch (e) { out.problems.push(cfg.label + ' could not remove the pill: ' + e.message); }
  }

  // footnote treatment: margin-aligned, muted ink, same family and size
  const dx = Math.round((sb.x + MARGIN_X) - nb.x);
  if (dx !== 0) {
    if (APPLY) note.x = note.x + dx;
    out.fixed.push(cfg.label + ' footnote x ' + Math.round(nb.x - sb.x) + ' -> ' + MARGIN_X);
  }
  const cur = (note.fills || [])[0];
  const curHex = cur && cur.color ? hexOf(cur.color) : 'none';
  if (curHex !== cfg.ink) {
    if (APPLY) note.fills = [{ type: 'SOLID', color: rgbOf(cfg.ink), opacity: 1 }];
    out.fixed.push(cfg.label + ' footnote ' + curHex + ' -> ' + cfg.ink);
  } else {
    out.skipped.push(cfg.label + ' footnote already ' + cfg.ink);
  }
  if (!pills.length) out.skipped.push(cfg.label + ' no accent pill behind the note');

  // verify
  const after = note.absoluteBoundingBox;
  const inkAfter = (note.fills || [])[0] && note.fills[0].color ? hexOf(note.fills[0].color) : 'none';
  out.verified.push(cfg.label + ' note "' + (note.characters || '').slice(0, 26) + '..." at x ' +
    Math.round(after.x - sb.x) + ', y ' + Math.round(after.y - sb.y) + ', ' + note.fontName.family + ' ' +
    note.fontName.style + ' ' + note.fontSize + ', ' + inkAfter +
    ', contrast vs frame ' + contrast(inkAfter, cfg.bg) + ':1');
  out.verified.push(cfg.label + ' ink != accent (' + (inkAfter !== cfg.accent) + '), note reactions=' + (note.reactions || []).length);

  for (const n of s.findAll(x => x.type === 'RECTANGLE' && (x.fills || []).some(f => f.type === 'SOLID' && f.color && hexOf(f.color) === cfg.accent))) {
    const b = n.absoluteBoundingBox;
    if (!b) continue;
    if (b.width >= 300 && b.height >= 40 && b.height <= 52 && b.y <= after.y && after.y <= b.y + b.height) {
      out.problems.push(cfg.label + ' an accent bar still sits behind the note ("' + n.name + '")');
    }
  }
}
return out;
