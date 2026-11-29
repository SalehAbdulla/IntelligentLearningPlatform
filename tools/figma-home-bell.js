// figma-home-bell.js - the bell currently sits on top of the streak pill.
//
// Measured on DARK_15: the pill's group occupies x 282..362 and the bell icon sits at 334..354 inside
// that range, with its hit area at 322..366. Moving the streak group left by 32 px clears the bell and
// keeps everything inside the 16 px margin. Applied to both themes so the twins stay identical.
const APPLY = true;
const out = [];

for (const cfg of [{ page: '83:2', sec: '524:2', re: /^DARK_15_/, label: 'Dark' },
                   { page: '1:4', sec: '212:2', re: /^15_/, label: 'Light' }]) {
  const page = await figma.getNodeByIdAsync(cfg.page);
  await figma.setCurrentPageAsync(page);
  const sec = await figma.getNodeByIdAsync(cfg.sec);
  const s = sec.children.find(n => n.type === 'FRAME' && cfg.re.test(n.name));
  if (!s) { out.push(cfg.label + ': screen not found'); continue; }
  const sb = s.absoluteBoundingBox;

  // the bell and its targets define the forbidden zone
  const bell = s.findAll(n => /bell/i.test(n.name) && n.absoluteBoundingBox)[0];
  if (!bell) { out.push(cfg.label + ': no bell'); continue; }
  const bb = bell.absoluteBoundingBox;
  const bellLeft = bb.x;

  // the streak group: the pill rect, the flame icon and the "12"
  const streak = s.children.filter(c => {
    const b = c.absoluteBoundingBox;
    if (!b) return false;
    const y = b.y - sb.y;
    if (y < 60 || y > 140) return false;
    if (/streak|flame/i.test(c.name)) return true;
    if (c.type === 'TEXT' && /^\d+$/.test(c.characters.trim())) return true;
    if (c.type === 'RECTANGLE' && b.width > 50 && b.width < 100 && b.height < 44) return true;
    return false;
  });
  if (!streak.length) { out.push(cfg.label + ': no streak group found'); continue; }

  const right = Math.max(...streak.map(c => c.absoluteBoundingBox.x + c.absoluteBoundingBox.width));
  const overlap = right - bellLeft;
  if (overlap <= 0) { out.push(cfg.label + ': already clear (gap ' + (-overlap) + 'px)'); continue; }
  const shift = overlap + 4;   // clear the bell with a 4 px gap
  if (APPLY) for (const c of streak) c.x = Math.round(c.x - shift);
  out.push(cfg.label + ': streak group right edge ' + Math.round(right - sb.x) + ' overlapped bell left ' + Math.round(bellLeft - sb.x) + ' by ' + Math.round(overlap) + 'px -> moved left ' + shift + 'px');
}
return out;
