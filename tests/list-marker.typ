// Unordered bullet lists use an inline 3pt square box aligned at -0.22em in
// both assignment and report modes, keeping markers vertically aligned on the
// first line of single-line, wrapped, and nested items.
#import "@preview/unofficial-monash-report:0.2.0": *
#let mode = sys.inputs.at("mode", default: "assignment")
#let mark(name) = box(width: 0pt, height: 0pt, [#metadata((anchor: name))])
#show: body => {
  show box.where(fill: monash-black): it => {
    if it.has("label") and it.label == <bullet-probe> { it } else {
      let fields = it.fields()
      let inner = fields.remove("body", default: none)
      let _ = fields.remove("label", default: none)
      [#box(..fields, [#metadata((bullet: true))#inner])<bullet-probe>]
    }
  }
  if mode == "report" {
    report(
      title: [Unordered List Markers],
      subtitle: [Regression test for square bullet alignment],
      unit: "UNIT0000 · Example Unit",
      author: [\[Your Name\]],
      date: none,
      body,
    )
  } else {
    assignment(
      title: [Unordered List Markers],
      author: [\[Your Name\]],
      student-id: [\[Student ID\]],
      unit: "UNIT0000 Example Unit",
      body,
    )
  }
}
#if mode == "report" [= Bullet List Alignment] else [
  #question(marks: 4)[Verify square bullet baseline alignment across list layouts.]
]
- #mark("single")Short single-line bullet item with inline code `marker` and $x^2 + y^2$.
- #mark("wrap-start")Longer bullet item designed to wrap across at least two lines in the
  body column so that we can verify the square marker remains aligned with the first line
  of the paragraph rather than floating at the top edge.#mark("wrap-end")
- #mark("level-1")Outer list item introducing nested levels:
  - #mark("level-2")Nested second-level item with inline math $a + b = c$.
    - #mark("level-3")Nested third-level item verifying consistent alignment and nesting.
  - #mark("level-2-wrap")Second-level sibling item wrapping onto a second line so nested
    multi-line items also keep the square marker aligned on their first line.#mark("level-2-end")
#context {
  let expected = box(width: 3pt, height: 3pt, fill: monash-black, baseline: -0.22em)
  assert.eq(list.marker, expected, message: "unexpected list marker contract")
  let at(name) = query(metadata)
    .find(m => type(m.value) == dictionary and m.value.at("anchor", default: none) == name)
    .location().position()
  let bullets = query(metadata)
    .filter(m => type(m.value) == dictionary and m.value.at("bullet", default: false))
    .map(m => m.location().position())
  let anchors = ("single", "wrap-start", "level-1", "level-2", "level-3", "level-2-wrap")
  assert.eq(bullets.len(), anchors.len(), message: "expected one rendered square bullet per item")
  // Both probes sit inside inline boxes on the first line of each item: the zero-height
  // text anchor sits on the baseline, and the 3pt square shifted by baseline: -0.22em
  // has its top at -3pt - 0.22em (-5.42pt at 11pt; an unshifted 0pt box sits at -3.00pt).
  let expected-dy = -3pt - 0.22 * text.size
  for (i, name) in anchors.enumerate() {
    let bullet = bullets.at(i)
    let line = at(name)
    assert.eq(bullet.page, line.page, message: name + " bullet on wrong page")
    assert(bullet.x < line.x, message: name + " bullet not left of text")
    let dy = bullet.y - line.y
    assert(
      calc.abs((dy - expected-dy).pt()) < 0.05,
      message: name + " bullet y-offset mismatch: " + repr((dy, expected-dy)),
    )
  }
  assert(at("wrap-end").y > at("wrap-start").y, message: "wrapped item stayed on one line")
  assert(at("level-2-end").y > at("level-2-wrap").y, message: "nested item stayed on one line")
  assert(at("level-1").x < at("level-2").x, message: "level 2 did not indent")
  assert(at("level-2").x < at("level-3").x, message: "level 3 did not indent")
  assert(bullets.at(2).x < bullets.at(3).x, message: "level 2 bullet did not indent")
  assert(bullets.at(3).x < bullets.at(4).x, message: "level 3 bullet did not indent")
}
