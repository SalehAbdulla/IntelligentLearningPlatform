// figma-chat-bubble-sync.js - convert the "Chemistry 101" chat bubbles to instances of the two masters and
// repair DARK_146's stray blue block.
//
//   node tools/figma-cli.js script uzTHnydXGeZSmImS5k2cLv tools/figma-chat-bubble-sync.js "chat bubble sync"
//
// Run tools/figma-chat-bubble-components.js first: this script refuses to run if the masters are missing.
//
// WHY A PLAN PER SCREEN. The master bubble is taller than 146's old 46 pt rectangles (it carries the time
// row), so every block under a bubble has to move. Each screen below declares the order of its blocks and
// the script stacks them from a start y with one gap, then moves whole blocks (a card is a rectangle plus
// its text siblings - moving the rectangle alone would tear the text away). Nothing is positioned by hand.
//
// DARK_144 is the reference conversation: Sara -> tombstone -> You -> Ali, with the loose "Meta time" text
// nodes and the loose tick that were floating at the frame root replaced by the component's own footer.
//
// DARK_146 is the slow-mode/muted state. Three changes beyond the bubble swap:
//  1. the blank blue bar (163:169) is deleted. It was never unlabelled - its label was painted #0A84FF on
//     #0A84FF - so the information it carried ("Muted by Haetham · until 15:30") is folded into the muted
//     notice above it, where it belongs, instead of being thrown away;
//  2. the muted notice is darkened from #F87171 to #B91C1C so white and #FECACA text is readable on it
//     (2.4:1 became 6.1:1 and 4.8:1), which matters now that it holds three lines;
//  3. the 0:30 countdown pill was #FBBF24 on an #FBBF24 banner, i.e. invisible, and its label wrapped to
//     "0:3 / 0". It becomes a #78350F badge with #FEF3C7 text and a 44 pt label box that does not wrap.
// The empty "Text" node at (28, 64) and the invisible "You" label are removed by the same pass: the first is
// a placeholder with no characters, the second is replaced by the master's sender line.
//
// Input bars are not touched: 144's is at y 764, 146's at y 764, both 44 pt tall with a 36 pt bottom margin.
//
// Idempotent: bubbles are looked up by the stable names set here ("Bubble · Sara" etc.). A second run moves
// nothing, recreates nothing, and reports the same geometry.
const APPLY = true;

const PAGE = '83:2';
const DS_PAGE = '1:2';
const GAP = 14;

const TEXT_PRIMARY = { r: 0.9451, g: 0.9608, b: 0.9765 };   // #F1F5F9
const MUTED_BANNER = { r: 0.7255, g: 0.1098, b: 0.1098 };   // #B91C1C
const MUTED_TEXT = { r: 0.9961, g: 0.7922, b: 0.7922 };     // #FECACA
const PILL = { r: 0.4706, g: 0.2078, b: 0.0588 };           // #78350F
const PILL_TEXT = { r: 0.9961, g: 0.9529, b: 0.7804 };      // #FEF3C7

const out = {
  masters: {}, bubbles: [], blocks: [], removed: [], deleted: [], repaired: [], verified: [], problems: [],
  alreadySynced: []
};

const page = await figma.getNodeByIdAsync(PAGE);
await figma.setCurrentPageAsync(page);
const ds = await figma.getNodeByIdAsync(DS_PAGE);

const inbound = ds.findOne(n => n.type === 'COMPONENT' && n.name === 'Message Bubble / Inbound');
const outbound = ds.findOne(n => n.type === 'COMPONENT' && n.name === 'Message Bubble / Outbound');
if (!inbound || !outbound) return { error: 'masters missing - run figma-chat-bubble-components.js first' };
out.masters = { inbound: inbound.id, outbound: outbound.id };

await figma.loadFontAsync({ family: 'Inter', style: 'Regular' });
await figma.loadFontAsync({ family: 'Inter', style: 'Semi Bold' });

const node = async id => { try { return await figma.getNodeByIdAsync(id); } catch (e) { return null; } };
const boxOf = n => { const b = n.absoluteBoundingBox; return b ? { x: b.x, y: b.y, w: b.width, h: b.height } : null; };

// MARK: plans

const PLANS = [
  {
    key: 'DARK_144',
    id: '163:75',
    startY: 140,
    // originals replaced by the masters; their text siblings go with them
    replace: ['163:86', '163:87', '163:88', '163:93', '163:95', '163:96', '163:97', '163:98'],
    // loose metadata the component now owns: 9:41, 9:42 + double tick, 9:43
    loose: ['2028:433', '2028:434', '2028:435', '2028:436'],
    items: [
      { bubble: { name: 'Bubble \u00b7 Sara', dir: 'inbound', x: 28, sender: 'Sara', message: 'Is the lab report due Sunday?', time: '9:41' } },
      { block: { name: 'tombstone', ids: ['163:89', '163:90', '163:91', '163:92'], gapBefore: 0 } },
      { bubble: { name: 'Bubble \u00b7 You', dir: 'outbound', x: 148, sender: 'You', message: 'Let us keep it to coursework.', time: '9:42' } },
      { bubble: { name: 'Bubble \u00b7 Ali', dir: 'inbound', x: 28, sender: 'Ali', message: 'Agreed, sorry.', time: '9:43' } }
    ]
  },
  {
    key: 'DARK_146',
    id: '163:141',
    startY: 202,
    replace: [
      '163:157', '163:158', '163:159',   // Sara
      '163:160', '163:161', '163:162',   // You
      '163:163', '163:164', '163:165'    // Ali
    ],
    loose: [
      '163:169',                          // the blank blue bar
      '163:149'                           // empty "Text" placeholder at 28,64
    ],
    items: [
      { bubble: { name: 'Bubble \u00b7 Sara', dir: 'inbound', x: 28, sender: 'Sara', message: 'Anyone free to revise tonight?', time: '14:20' } },
      { bubble: { name: 'Bubble \u00b7 You', dir: 'outbound', x: 148, sender: 'You', message: 'Yes, after 7.', time: '14:21' } },
      { bubble: { name: 'Bubble \u00b7 Ali', dir: 'inbound', x: 28, sender: 'Ali', message: 'Count me in.', time: '14:22' } },
      {
        notice: {
          rect: '163:166', title: '163:167', body: '163:168', meta: '163:170',
          gapBefore: 0, height: 96, yTitle: 12, yBody: 34, yMeta: 70
        }
      }
    ],
    countdown: { pill: '163:155', label: '163:156' }
  }
];

function ensureBubble(frame, spec, masters) {
  let inst = frame.findOne(n => n.type === 'INSTANCE' && n.name === spec.name);
  if (!inst) {
    if (!APPLY) return null;
    const master = spec.dir === 'outbound' ? masters.outbound : masters.inbound;
    inst = master.createInstance();
    inst.name = spec.name;
    frame.appendChild(inst);
  }
  const setText = (child, value) => {
    const t = inst.findOne(n => n.name === child);
    if (!t) { out.problems.push(spec.name + ' has no ' + child + ' layer'); return; }
    if (t.characters !== value) t.characters = value;
  };
  setText('Sender', spec.sender);
  setText('Message', spec.message);
  setText('Time', spec.time);
  return inst;
}

function moveBlock(nodes, newTopAbs) {
  // `absoluteBoundingBox` is page-space, while a node's own `y` is parent-space. A delta is the same in
  // both, so the target is passed in page-space and the delta applied to the relative y.
  const tops = nodes.map(n => boxOf(n)).filter(Boolean).map(b => b.y);
  if (!tops.length) return 0;
  const oldTop = Math.min(...tops);
  const delta = newTopAbs - oldTop;
  for (const n of nodes) { if (APPLY) n.y = Math.round(n.y + delta); }
  const bottoms = nodes.map(n => boxOf(n)).filter(Boolean).map(b => b.y + b.h);
  return Math.max(...bottoms) - newTopAbs;
}



// MARK: apply the plans

for (const plan of PLANS) {
  const frame = await node(plan.id);
  if (!frame) { out.problems.push(plan.key + ' frame missing'); continue; }

  const bounds = [];
  let y = plan.startY;

  for (const item of plan.items) {
    if (item.bubble) {
      const inst = ensureBubble(frame, item.bubble, { inbound, outbound });
      if (!inst) { out.problems.push(plan.key + ' could not create ' + item.bubble.name); continue; }
      if (APPLY) { inst.x = item.bubble.x; inst.y = y; }
      const h = Math.round(inst.height);
      bounds.push({ name: item.bubble.name, top: y, bottom: y + h, h });
      out.bubbles.push(plan.key + ' ' + item.bubble.name + ' ' + Math.round(inst.width) + 'x' + h +
        ' at ' + item.bubble.x + ',' + y + ' [' + item.bubble.time + ']');
      y += h + GAP;
      continue;
    }

    if (item.block) {
      const nodes = [];
      for (const id of item.block.ids) { const n = await node(id); if (n) nodes.push(n); }
      if (!nodes.length) { out.problems.push(plan.key + ' block "' + item.block.name + '" has no nodes'); continue; }
      const top = y + (item.block.gapBefore || 0);
      const h = moveBlock(nodes, frame.absoluteBoundingBox.y + top);
      bounds.push({ name: item.block.name, top, bottom: top + h, h });
      out.blocks.push(plan.key + ' ' + item.block.name + ' ' + Math.round(h) + ' tall at ' + top);
      y = top + h + GAP;
      continue;
    }

    if (item.notice) {
      const spec = item.notice;
      const rect = await node(spec.rect);
      const title = await node(spec.title);
      const body = await node(spec.body);
      const meta = await node(spec.meta);
      if (!rect || !title || !body || !meta) { out.problems.push(plan.key + ' notice is incomplete'); continue; }
      const top = y + (spec.gapBefore || 0);
      if (APPLY) {
        rect.y = top;
        rect.resize(334, spec.height);
        rect.fills = [{ type: 'SOLID', color: MUTED_BANNER }];
        title.y = top + spec.yTitle;
        title.fills = [{ type: 'SOLID', color: TEXT_PRIMARY }];
        body.y = top + spec.yBody;
        body.fills = [{ type: 'SOLID', color: MUTED_TEXT }];
        meta.y = top + spec.yMeta;
        meta.x = 46;
        meta.resize(300, 15);
        meta.fills = [{ type: 'SOLID', color: MUTED_TEXT }];
        meta.name = 'Notice \u00b7 meta';
      }
      bounds.push({ name: 'muted notice', top, bottom: top + spec.height, h: spec.height });
      out.repaired.push(plan.key + ' muted notice ' + spec.height + ' tall at ' + top +
        ', meta "' + meta.characters + '" moved inside it');
      y = top + spec.height + GAP;
      continue;
    }
  }

  // originals only go once the masters are in place, so a failed run cannot lose the conversation
  for (const id of plan.replace.concat(plan.loose)) {
    const n = await node(id);
    if (!n) continue;
    const name = n.name;
    if (APPLY) n.remove();
    out.deleted.push(plan.key + ' removed ' + id + ' "' + name + '"');
  }

  if (plan.countdown) {
    const pill = await node(plan.countdown.pill);
    const label = await node(plan.countdown.label);
    if (pill && label) {
      if (APPLY) {
        pill.fills = [{ type: 'SOLID', color: PILL }];
        label.x = 300;
        label.y = pill.y;
        label.resize(44, 34);
        label.textAlignHorizontal = 'CENTER';
        label.textAlignVertical = 'CENTER';
        label.fills = [{ type: 'SOLID', color: PILL_TEXT }];
      }
      out.repaired.push(plan.key + ' countdown badge readable, label 44x34 centred (was 30 wide, wrapped)');
    }
  }

  // nothing may touch another block, and the input bar must still be where it was
  const sorted = bounds.slice().sort((a, b) => a.top - b.top);
  for (let i = 1; i < sorted.length; i++) {
    if (sorted[i].top < sorted[i - 1].bottom) {
      out.problems.push(plan.key + ' overlap: ' + sorted[i - 1].name + ' ends ' + sorted[i - 1].bottom +
        ', ' + sorted[i].name + ' starts ' + sorted[i].top);
    }
    out.verified.push(plan.key + ' gap ' + Math.round(sorted[i].top - sorted[i - 1].bottom) + ' pt between ' +
      sorted[i - 1].name + ' and ' + sorted[i].name);
  }
  const bars = frame.findAll(n => n.type === 'RECTANGLE' && Math.round(n.height) === 44 &&
    Math.round(n.width) > 200 && Math.round(n.y) >= 700);
  for (const b of bars) {
    const overlap = bounds.some(x => b.y < x.bottom && b.y + b.height > x.top);
    out.verified.push(plan.key + ' input bar ' + Math.round(b.width) + 'x44 at ' + Math.round(b.x) + ',' + Math.round(b.y) +
      (overlap ? ' OVERLAPPED' : ' clear'));
    if (overlap) out.problems.push(plan.key + ' input bar is overlapped by a block');
  }
  const instances = frame.findAll(n => n.type === 'INSTANCE' && /^Bubble \u00b7 /.test(n.name));
  out.verified.push(plan.key + ' bubble instances: ' + instances.map(n => n.name.replace('Bubble \u00b7 ', '') + '=' + Math.round(n.height)).join(', '));
  if (instances.length !== 3) out.problems.push(plan.key + ' expected 3 bubble instances, found ' + instances.length);
}

return out;
