// figma-repoint-crosspage.js - make Dark-page reactions point at Dark screens, not their Light twins.
//
//   node tools/figma-cli.js script uzTHnydXGeZSmImS5k2cLv tools/figma-repoint-crosspage.js "repoint"
//
// FOUND BY tools/figma-flow-walk.js. Nineteen reactions on the F16/F17 Dark screens (142–154) carry a
// destination on the Light page - e.g. DARK_142's control points at node 157:47, which is the Light
// "146_GroupChat_SlowMode_Muted". The API stores that happily and Present mode does nothing with it, so
// those taps are dead in exactly the flows a marker might explore.
//
// The fix is mechanical because the twin keeps its number: read the destination's name, take its leading
// NN, and point the action at `DARK_NN_…` on this page. Only `destinationId` changes - transition, easing
// and every other action property are preserved. Anything that cannot be matched is left alone and listed.
const APPLY = true;

const page = await figma.getNodeByIdAsync('83:2');
await figma.setCurrentPageAsync(page);
const sec = await figma.getNodeByIdAsync('524:2');
const screens = sec.children.filter(n => n.type === 'FRAME' && /^DARK_\d{2,3}/.test(n.name));
const byNum = new Map();
for (const s of screens) {
  const m = s.name.match(/^DARK_(\d{2,3})/);
  if (m && !byNum.has(parseInt(m[1], 10))) byNum.set(parseInt(m[1], 10), s);
}

const out = { repointed: 0, screensTouched: 0, kept: [], details: [] };

for (const s of screens) {
  const nodes = [];
  if (s.reactions && s.reactions.length) nodes.push(s);
  for (const d of s.findAll(() => true)) if (d.reactions && d.reactions.length) nodes.push(d);

  let touched = 0;
  for (const n of nodes) {
    let changed = false;
    let copy;
    try { copy = JSON.parse(JSON.stringify(n.reactions)); } catch (e) { continue; }
    for (const r of copy) {
      for (const a of (r.actions || [])) {
        if (!a.destinationId) continue;
        let dest = null;
        try { dest = await figma.getNodeByIdAsync(a.destinationId); } catch (e) { dest = null; }
        if (dest) {
          let p = dest;
          while (p && p.type !== 'PAGE') p = p.parent;
          if (p && p.id === page.id) continue;          // already same page: leave it
        }
        const name = dest ? dest.name : '';
        const m = name.match(/^(?:DARK_)?(\d{2,3})/);
        const target = m ? byNum.get(parseInt(m[1], 10)) : null;
        if (!target) { out.kept.push(s.name.slice(0, 20) + ' "' + n.name.slice(0, 18) + '" -> ' + a.destinationId + ' "' + name.slice(0, 24) + '" (no Dark twin)'); continue; }
        a.destinationId = target.id;
        changed = true;
        out.repointed++;
        if (out.details.length < 14) out.details.push(s.name.slice(0, 18) + ' "' + n.name.slice(0, 16) + '": ' + name.slice(0, 22) + ' -> ' + target.name.slice(0, 24));
      }
    }
    if (!changed) continue;
    if (APPLY) {
      try { n.reactions = copy; touched++; } catch (e) { out.kept.push('assign failed on ' + n.id + ': ' + e.message.slice(0, 40)); }
    } else touched++;
  }
  if (touched) out.screensTouched++;
}
return out;
