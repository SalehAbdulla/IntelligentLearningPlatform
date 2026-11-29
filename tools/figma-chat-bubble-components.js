// figma-chat-bubble-components.js - the two master chat bubbles, built once on the Design System page.
//
//   node tools/figma-cli.js script uzTHnydXGeZSmImS5k2cLv tools/figma-chat-bubble-components.js "chat bubble masters"
//
// WHY THEY EXIST. DARK_144 (hidden message) and DARK_146 (slow mode / muted) are the same "Chemistry 101"
// conversation drawn twice, and they had drifted: 144 has timestamps and one double tick, 146 has neither;
// 144's inbound bubble is #1E293B, 146's is #0B1220; 144's outbound is #0B2B4A with a "You" label, 146's is
// bright #0A84FF with the "You" label also painted #0A84FF (invisible). Every bubble was a loose rectangle
// plus loose text nodes, so nothing could keep them in step.
//
// THE MASTERS. `Message Bubble / Inbound` and `Message Bubble / Outbound` are auto-layout components so an
// instance grows with its text and a bubble can never again be missing its metadata:
//   · Sender  13 pt  #CBD5E1 (inbound) / #93C5FD (outbound, "You" by default)
//   · Message 15 pt  #F1F5F9
//   · Time    11 pt  #94A3B8, right-aligned in a footer row
//   · Read receipt  two 1.4 pt checks in #0A84FF, outbound only, beside the time
// Text inside an instance is overridden per message; nothing else has to be rebuilt.
//
// Widths are fixed per direction (260 inbound / 214 outbound) so every bubble of one direction matches.
// Idempotent: an existing master of the same name is reported and re-checked, never duplicated.
const APPLY = true;

const DS_PAGE = '1:2';
const DS_FRAME = '1:2729';
const ORIGIN = { x: 420, y: 2372 };      // free board space below the Quiz / Ring / TopBar row
const GAP = 60;

const INBOUND = {
  name: 'Message Bubble / Inbound',
  width: 260,
  fill: { r: 0.1176, g: 0.1608, b: 0.2314 },        // #1E293B
  senderColor: { r: 0.7961, g: 0.8353, b: 0.8824 },  // #CBD5E1
  sender: 'Sara',
  message: 'Is the lab report due Sunday?',
  time: '9:41',
  ticks: false
};
const OUTBOUND = {
  name: 'Message Bubble / Outbound',
  width: 214,
  fill: { r: 0.0431, g: 0.1686, b: 0.2902 },        // #0B2B4A
  senderColor: { r: 0.5765, g: 0.7725, b: 0.9922 },  // #93C5FD
  sender: 'You',
  message: 'Let us keep it to coursework.',
  time: '9:42',
  ticks: true
};

const TEXT_PRIMARY = { r: 0.9451, g: 0.9608, b: 0.9765 };   // #F1F5F9
const TEXT_META = { r: 0.5804, g: 0.6392, b: 0.7216 };      // #94A3B8
const TICK = '#0A84FF';

const out = { created: [], found: [], verified: [], problems: [] };

const ds = await figma.getNodeByIdAsync(DS_PAGE);
await figma.setCurrentPageAsync(ds);
const board = await figma.getNodeByIdAsync(DS_FRAME);
if (!board) return { error: 'Design System board not found' };

await figma.loadFontAsync({ family: 'Inter', style: 'Regular' });
await figma.loadFontAsync({ family: 'Inter', style: 'Semi Bold' });

// A component must hug its content vertically and stay fixed at the width its direction uses. `resize`
// forces the primary axis back to FIXED, so the sizing mode is re-asserted after it, every time.
function normalise(cfg, comp) {
  comp.counterAxisSizingMode = 'FIXED';
  comp.resize(cfg.width, Math.max(1, comp.height));
  comp.primaryAxisSizingMode = 'AUTO';
}

function check(cfg, comp) {
  const sender = comp.findOne(n => n.name === 'Sender');
  const message = comp.findOne(n => n.name === 'Message');
  const time = comp.findOne(n => n.name === 'Time');
  const tick = comp.findOne(n => n.name === 'Read receipt');
  out.verified.push(cfg.name + ': ' + Math.round(comp.width) + ' wide, ' + Math.round(comp.height) +
    ' tall, ' + comp.layoutMode + '/' + comp.primaryAxisSizingMode +
    ', sender="' + (sender && sender.characters) + '"' +
    ', time="' + (time && time.characters) + '"' +
    ', ticks=' + (tick ? 'yes' : 'no'));
  if (!sender || !message || !time) out.problems.push(cfg.name + ' is missing a metadata field');
  if (comp.layoutMode !== 'VERTICAL' || comp.primaryAxisSizingMode !== 'AUTO') {
    out.problems.push(cfg.name + ' is not a hugging vertical auto-layout');
  }
  if (cfg.ticks && !tick) out.problems.push(cfg.name + ' has no read receipt');
  if (!cfg.ticks && tick) out.problems.push(cfg.name + ' should not carry a read receipt');
}

function build(cfg, x) {
  const comp = figma.createComponent();
  comp.name = cfg.name;
  board.appendChild(comp);
  comp.description = 'Master chat bubble. Override Sender / Message / Time per message; the time and the read receipt are part of the component, so a bubble cannot ship without them.';
  comp.fills = [{ type: 'SOLID', color: cfg.fill }];
  comp.cornerRadius = 16;
  comp.clipsContent = false;
  comp.layoutMode = 'VERTICAL';
  comp.primaryAxisSizingMode = 'AUTO';
  comp.counterAxisSizingMode = 'FIXED';
  comp.itemSpacing = 2;
  comp.paddingTop = 10;
  comp.paddingBottom = 10;
  comp.paddingLeft = 12;
  comp.paddingRight = 12;
  comp.resize(cfg.width, 10);

  const sender = figma.createText();
  sender.name = 'Sender';
  sender.fontName = { family: 'Inter', style: 'Semi Bold' };
  sender.fontSize = 13;
  sender.lineHeight = { unit: 'PIXELS', value: 16 };
  sender.fills = [{ type: 'SOLID', color: cfg.senderColor }];
  sender.characters = cfg.sender;
  comp.appendChild(sender);
  sender.textAutoResize = 'HEIGHT';
  sender.layoutSizingHorizontal = 'FILL';
  sender.layoutSizingVertical = 'HUG';

  const message = figma.createText();
  message.name = 'Message';
  message.fontName = { family: 'Inter', style: 'Regular' };
  message.fontSize = 15;
  message.lineHeight = { unit: 'PIXELS', value: 20 };
  message.fills = [{ type: 'SOLID', color: TEXT_PRIMARY }];
  message.characters = cfg.message;
  comp.appendChild(message);
  message.textAutoResize = 'HEIGHT';
  message.layoutSizingHorizontal = 'FILL';
  message.layoutSizingVertical = 'HUG';

  const footer = figma.createFrame();
  footer.name = 'Meta';
  footer.fills = [];
  footer.layoutMode = 'HORIZONTAL';
  footer.primaryAxisSizingMode = 'FIXED';
  footer.counterAxisSizingMode = 'AUTO';
  footer.itemSpacing = 4;
  footer.paddingTop = 2;
  footer.paddingBottom = 0;
  footer.paddingLeft = 0;
  footer.paddingRight = 0;
  footer.primaryAxisAlignItems = 'MAX';
  footer.counterAxisAlignItems = 'CENTER';
  comp.appendChild(footer);
  footer.layoutSizingHorizontal = 'FILL';
  footer.layoutSizingVertical = 'HUG';

  const time = figma.createText();
  time.name = 'Time';
  time.fontName = { family: 'Inter', style: 'Regular' };
  time.fontSize = 11;
  time.lineHeight = { unit: 'PIXELS', value: 13 };
  time.fills = [{ type: 'SOLID', color: TEXT_META }];
  time.characters = cfg.time;
  footer.appendChild(time);
  time.textAutoResize = 'WIDTH_AND_HEIGHT';
  time.layoutSizingHorizontal = 'HUG';
  time.layoutSizingVertical = 'HUG';

  if (cfg.ticks) {
    const svg = '<svg xmlns="http://www.w3.org/2000/svg" width="15" height="9" viewBox="0 0 15 9">' +
      '<path d="M1 5.2 L3.4 7.6 L8.6 1.4" fill="none" stroke="' + TICK + '" stroke-width="1.4" stroke-linecap="round" stroke-linejoin="round"/>' +
      '<path d="M6.2 5.2 L8.6 7.6 L13.8 1.4" fill="none" stroke="' + TICK + '" stroke-width="1.4" stroke-linecap="round" stroke-linejoin="round"/>' +
      '</svg>';
    const tick = figma.createNodeFromSvg(svg);
    tick.name = 'Read receipt';
    footer.appendChild(tick);
    tick.resize(15, 9);
    tick.layoutSizingHorizontal = 'FIXED';
    tick.layoutSizingVertical = 'FIXED';
  }

  comp.x = x;
  comp.y = ORIGIN.y;
  normalise(cfg, comp);
  return comp;
}

let slot = 0;

// Earlier runs created these components as page children, which left same-position duplicates. Keep one
// per name, move it onto the board, and delete the rest. No instances exist at this point by design: the
// screens are converted by figma-chat-bubble-sync.js only after this script reports no problems.
for (const cfg of [INBOUND, OUTBOUND]) {
  const matches = ds.findAll(n => n.type === 'COMPONENT' && n.name === cfg.name);
  for (const extra of matches.slice(1)) { extra.remove(); out.cleaned = (out.cleaned || 0) + 1; }
  if (matches[0] && matches[0].parent !== board) {
    board.appendChild(matches[0]);
    out.cleaned = (out.cleaned || 0) + 1;
  }
}

for (const cfg of [INBOUND, OUTBOUND]) {
  const existing = board.children.find(n => (n.type === 'COMPONENT' || n.type === 'COMPONENT_SET') && n.name === cfg.name);
  if (existing) {
    out.found.push(cfg.name);
    existing.x = ORIGIN.x + slot * (INBOUND.width + GAP);
    existing.y = ORIGIN.y;
    normalise(cfg, existing);
    check(cfg, existing);
    slot += 1;
    continue;
  }
  if (!APPLY) { out.created.push(cfg.name + ' WOULD be created'); slot += 1; continue; }
  const comp = build(cfg, ORIGIN.x + slot * (INBOUND.width + GAP));
  out.created.push(cfg.name + ' at ' + Math.round(comp.x) + ',' + Math.round(comp.y));
  check(cfg, comp);
  slot += 1;
}

return out;

