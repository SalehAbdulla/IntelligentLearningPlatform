// figma-flow-walk.js - read-only pre-flight for P6-2: can the ten flows actually be walked?
//
//   node tools/figma-cli.js script uzTHnydXGeZSmImS5k2cLv tools/figma-flow-walk.js "flow pre-flight"
//
// A human still has to press Play and judge feel. What a script can do is prove the graph: every flow
// start resolves, every reaction's destination exists on the SAME page (a cross-page NAVIGATE is stored
// happily by the API and does nothing in Present mode), and every screen reachable from a flow start has
// a way onward. Broken destinations anywhere on the page are reported separately, because they are the
// "button appears wired, nothing happens" failure and that is what a marker remembers.
const out = { flows: [], brokenDestinations: 0, brokenSamples: [], crossPage: 0, crossPageSamples: [], orphanReach: [] };

const page = await figma.getNodeByIdAsync('83:2');
await figma.setCurrentPageAsync(page);
const sec = await figma.getNodeByIdAsync('524:2');
const screens = sec.children.filter(n => n.type === 'FRAME' && /^DARK_\d{2,3}/.test(n.name));
const byId = new Map(screens.map(s => [s.id, s]));

// every screen that a node belongs to
function screenOf(node) {
  let n = node;
  while (n && n.parent && n.parent.id !== sec.id) n = n.parent;
  return n && byId.has(n.id) ? n : null;
}

// resolve a destinationId to a screen on this page, reporting what happened
async function resolve(destId) {
  if (!destId) return { ok: false, why: 'no destination' };
  let node = null;
  try { node = await figma.getNodeByIdAsync(destId); } catch (e) { return { ok: false, why: 'missing ' + destId }; }
  if (!node) return { ok: false, why: 'missing ' + destId };
  let p = node;
  while (p && p.type !== 'PAGE') p = p.parent;
  if (!p || p.id !== page.id) return { ok: false, why: 'cross-page ' + destId, cross: true };
  const s = screenOf(node);
  return s ? { ok: true, screen: s } : { ok: false, why: 'not inside a screen: ' + destId };
}

// outgoing edges for one screen
async function edgesOf(s) {
  const found = [];
  const nodes = [];
  if (s.reactions && s.reactions.length) nodes.push(s);
  for (const d of s.findAll(() => true)) if (d.reactions && d.reactions.length) nodes.push(d);
  for (const n of nodes) {
    for (const r of n.reactions) {
      for (const a of (r.actions || [])) {
        if (a.destinationId) found.push(a.destinationId);
      }
    }
  }
  return found;
}

// 1. global broken-link audit
for (const s of screens) {
  for (const d of await edgesOf(s)) {
    const res = await resolve(d);
    if (res.ok) continue;
    if (res.cross) { out.crossPage++; if (out.crossPageSamples.length < 6) out.crossPageSamples.push(s.name.slice(0, 20) + ' -> ' + res.why); }
    else { out.brokenDestinations++; if (out.brokenSamples.length < 6) out.brokenSamples.push(s.name.slice(0, 20) + ' -> ' + res.why); }
  }
}

// 2. walk each named flow
for (const f of page.flowStartingPoints) {
  const start = await figma.getNodeByIdAsync(f.nodeId);
  let s0 = start ? screenOf(start) : null;
  if (!s0 && start && start.type === 'FRAME' && byId.has(start.id)) s0 = start;
  if (!s0) { out.flows.push({ name: f.name, error: 'start frame does not resolve to a screen' }); continue; }
  const seen = new Set([s0.id]);
  const queue = [{ s: s0, d: 0 }];
  let edges = 0, maxDepth = 0, noExit = [];
  while (queue.length) {
    const { s, d } = queue.shift();
    maxDepth = Math.max(maxDepth, d);
    const dests = await edgesOf(s);
    let onward = 0;
    for (const dest of dests) {
      const r = await resolve(dest);
      if (!r.ok) continue;
      onward++;
      edges++;
      if (!seen.has(r.screen.id)) { seen.add(r.screen.id); queue.push({ s: r.screen, d: d + 1 }); }
    }
    if (!onward) noExit.push(s.name.replace(/^DARK_/, '').slice(0, 22));
  }
  out.flows.push({ name: f.name, start: s0.name.replace(/^DARK_/, '').slice(0, 26), screens: seen.size, edges, depth: maxDepth, noExit: noExit.slice(0, 4), noExitCount: noExit.length });
}

// 3. screens no flow reaches (they may still be reachable from the tab bar, which is fine - recorded only)
const reachedAnywhere = new Set();
for (const s of screens) {
  const d = await edgesOf(s);
  for (const dest of d) { const r = await resolve(dest); if (r.ok) reachedAnywhere.add(r.screen.id); }
}
const starts = new Set(page.flowStartingPoints.map(f => f.nodeId));
for (const s of screens) {
  const isStart = page.flowStartingPoints.some(f => f.nodeId === s.id);
  if (!reachedAnywhere.has(s.id) && !isStart) out.orphanReach.push(s.name.replace(/^DARK_/, '').slice(0, 24));
}
out.orphanCount = out.orphanReach.length;
out.orphanReach = out.orphanReach.slice(0, 10);
return out;
