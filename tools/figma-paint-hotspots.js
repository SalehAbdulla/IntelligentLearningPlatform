// figma-paint-hotspots.js - give every reaction-carrying layer that paints nothing a 1% white fill.
//
// WHY
//   A Figma layer with no fill and no stroke is click-through: its ON_CLICK reaction never fires
//   because the pointer falls through to whatever is behind it. Screens built by different scripts
//   keep reintroducing these, so this sweep is idempotent and safe to re-run before a demo. It only
//   touches layers that already carry a reaction, and 1% white is invisible on every surface in the
//   file, so the visuals do not change.
//
//   node tools/figma-cli.js script uzTHnydXGeZSmImS5k2cLv tools/figma-paint-hotspots.js "paint hotspots"
const out = [];
const page = await figma.getNodeByIdAsync('83:2');
await page.loadAsync();
await figma.setCurrentPageAsync(page);
let painted = 0;
for (const n of page.findAll(x => (x.reactions || []).length > 0)) {
  if (!n.visible) continue;
  const paints = (n.fills || []).length + (n.strokes || []).length;
  const kids = ('children' in n) ? n.children.length : 0;
  if (paints === 0 && kids === 0) {
    n.fills = [{ type: 'SOLID', color: { r: 1, g: 1, b: 1 }, opacity: 0.01 }];
    painted++;
    if (painted <= 10) out.push('painted ' + n.id + ' ' + JSON.stringify(n.name));
  }
}
if (painted > 10) out.push('... and ' + (painted - 10) + ' more');
out.push('SUMMARY hotspots painted=' + painted);
return out.join('\n');
