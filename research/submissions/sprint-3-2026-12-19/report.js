/* report.js - small, dependency-free enhancements for the sprint report.
 *
 * WHAT IT DOES, AND WHY SO LITTLE
 *   The report must render identically in a browser and in the headless PDF printer. Anything
 *   clever (data fetched at runtime, animations, layout measured by script) risks printing as a
 *   blank page. So this file only:
 *     1. writes the generated date, so a stale PDF is obvious,
 *     2. numbers the figures, so a caption can say "Figure 3" without hard-coding it,
 *     3. counts the ticked boxes and prints "n of m" in the summary, so the checklist cannot
 *        disagree with itself,
 *     4. marks a checklist item's state from its own text ("[x]" vs "[ ]") when it has no class.
 *
 * Every value it writes is derived from the document itself. Nothing here decides content.
 */
(function () {
  'use strict';

  // 1 - generation date. Set data-generated on <body> to override (the PDF build does this).
  var stamp = document.body.getAttribute('data-generated');
  var target = document.querySelector('[data-generated-date]');
  if (target) {
    target.textContent = stamp || new Date().toISOString().slice(0, 10);
  }

  // 2 - figure numbering, in document order.
  var figures = document.querySelectorAll('figure');
  Array.prototype.forEach.call(figures, function (figure, index) {
    var label = figure.querySelector('[data-figure-number]');
    if (label) label.textContent = 'Figure ' + (index + 1);
  });

  // 3 - tick counts, per list, written into [data-tick-summary] with a matching data-tick-group.
  var summaries = document.querySelectorAll('[data-tick-summary]');
  Array.prototype.forEach.call(summaries, function (node) {
    var group = node.getAttribute('data-tick-summary');
    var items = document.querySelectorAll('ul.tasks[data-group="' + group + '"] li');
    var done = document.querySelectorAll('ul.tasks[data-group="' + group + '"] li.done');
    if (items.length) node.textContent = done.length + ' of ' + items.length + ' complete';
  });

  // 4 - infer state from the text when the author wrote "[x] " / "[ ] " instead of a class.
  Array.prototype.forEach.call(document.querySelectorAll('ul.tasks li'), function (item) {
    var text = item.textContent.trim();
    if (item.classList.contains('done')) return;
    if (/^\[x\]/i.test(text)) {
      item.classList.add('done');
      item.textContent = text.replace(/^\[x\]\s*/i, '');
    } else if (/^\[\s\]/.test(text)) {
      item.textContent = text.replace(/^\[\s\]\s*/, '');
    }
  });
})();
