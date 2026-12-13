// figma-remove-apple.js - execute D-6 on the one screen that still shows the control.
//
//   node tools/figma-cli.js script uzTHnydXGeZSmImS5k2cLv tools/figma-remove-apple.js "D-6"
//
// D-6 (decided, §7) removes "Continue with Apple" from 05 and 07. Measured on 13 Nov 2026: **07 has no
// such button** - only 05 does - and it carries no reaction, i.e. it is a dead control on the sign-up
// screen, which is the worst place for one. The docs already say email/password only (docs/03 A05,
// docs/04), so the frame is the last contradiction.
//
// The removal is three steps, each reported: delete the label, delete the plate that held it, and close
// the gap by moving the legal line up to sit 28 px under the primary CTA. Nothing else moves.
const page = await figma.getNodeByIdAsync('83:2');
await figma.setCurrentPageAsync(page);
const sec = await figma.getNodeByIdAsync('524:2');
const s = sec.children.find(n => n.type === 'FRAME' && /^DARK_05_/.test(n.name));
if (!s) return { error: 'DARK_05 not found' };

const sb = s.absoluteBoundingBox;
const label = s.findAll(n => n.type === 'TEXT' && /^Continue with Apple$/i.test(n.characters.trim()))[0];
if (!label) return { error: 'label not found - already removed?' };
const lb = label.absoluteBoundingBox;
const cx = lb.x + lb.width / 2, cy = lb.y + lb.height / 2;

const plate = s.findAll(n => {
  if (n.type !== 'RECTANGLE' && n.type !== 'FRAME') return false;
  const b = n.absoluteBoundingBox;
  if (!b) return false;
  return b.width >= 290 && b.height >= 40 && b.height <= 70 && cx >= b.x && cx <= b.x + b.width && cy >= b.y && cy <= b.y + b.height;
})[0];

const tos = s.findAll(n => n.type === 'TEXT' && /^By continuing/i.test(n.characters.trim()))[0];
const out = { labelY: Math.round(lb.y - sb.y), plateY: plate ? Math.round(plate.absoluteBoundingBox.y - sb.y) : null, plateH: plate ? Math.round(plate.absoluteBoundingBox.height) : null, tosBefore: tos ? Math.round(tos.y) : null };

label.remove();
if (plate) plate.remove();

// close the gap: legal line sits 28 px under the primary CTA's bottom edge
if (tos) {
  const cta = s.findAll(n => n.type === 'RECTANGLE' && n.width >= 330 && n.width <= 340 && n.absoluteBoundingBox && n !== plate)
    .filter(n => n.absoluteBoundingBox.y + n.absoluteBoundingBox.height < lb.y)
    .sort((a, b) => b.absoluteBoundingBox.y - a.absoluteBoundingBox.y)[0];
  if (cta) {
    const ctaBottom = cta.absoluteBoundingBox.y + cta.absoluteBoundingBox.height;
    tos.y = Math.round(ctaBottom - sb.y + 28);
  }
  out.tosAfter = Math.round(tos.y);
}

out.remainingAppleText = s.findAll(n => n.type === 'TEXT' && /apple/i.test(n.characters)).length;
out.flagged = s.findAll(n => n.type === 'TEXT' && /^(Continue with Apple)$/i.test(n.characters.trim())).length;
return out;
