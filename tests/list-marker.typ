// Unordered bullet lists use distinct, x-height-aligned markers per nesting level
// (filled square, hollow square, short dash) in both assignment and report modes.
#import "@preview/unofficial-monash-report:0.2.0": *
#import "../src/design.typ": square-bullet-size, square-bullet-baseline, hollow-bullet-stroke
#import "../src/design.typ": dash-bullet-width, dash-bullet-height, dash-bullet-baseline
#let mode = sys.inputs.at("mode", default: "assignment")
#let mark(name) = box(width: 0pt, height: 0pt, [#metadata((anchor: name))])
#show: body => {
  show box: it => {
    if it.has("label") and it.label == <bullet-probe> {
      it
    } else if it.width == square-bullet-size and it.height == square-bullet-size and (
      it.fill == monash-black
    ) {
      let fields = it.fields()
      let inner = fields.remove("body", default: none)
      let _ = fields.remove("label", default: none)
      [#box(..fields, [#metadata((bullet: "filled"))#inner])<bullet-probe>]
    } else if it.width == square-bullet-size and it.height == square-bullet-size and (
      it.fill == none and it.stroke != none
    ) {
      let fields = it.fields()
      let inner = fields.remove("body", default: none)
      let _ = fields.remove("label", default: none)
      [#box(..fields, [#metadata((bullet: "hollow"))#inner])<bullet-probe>]
    } else if it.width == dash-bullet-width and it.height == dash-bullet-height and (
      it.fill == monash-black
    ) {
      let fields = it.fields()
      let inner = fields.remove("body", default: none)
      let _ = fields.remove("label", default: none)
      [#box(..fields, [#metadata((bullet: "dash"))#inner])<bullet-probe>]
    } else { it }
  }
  if mode == "report" {
    report(
      title: [Unordered List Markers],
      subtitle: [Regression test for nested bullet markers],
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
  #question(marks: 4)[Verify nested bullet markers and baseline alignment across list layouts.]
]
- #mark("single")Short single-line bullet item with inline code `marker` and $x^2 + y^2$.
- #mark("wrap-start")Longer bullet item designed to wrap across at least two lines in the
  body column so that we can verify the square marker remains aligned with the first line
  of the paragraph rather than floating at the top edge.#mark("wrap-end")
- #mark("level-1")Outer list item introducing nested levels:
  - #mark("level-2")Nested second-level item with inline math $a + b = c$.
    - #mark("level-3")Nested third-level item verifying distinct dash marker and alignment.
  - #mark("level-2-wrap")Second-level sibling item wrapping onto a second line so nested
    multi-line items keep their hollow square marker aligned on the first line.#mark("level-2-end")
#context {
  let expected = (
    box(
      width: square-bullet-size, height: square-bullet-size, fill: monash-black,
      baseline: square-bullet-baseline,
    ),
    box(
      width: square-bullet-size, height: square-bullet-size,
      stroke: hollow-bullet-stroke + monash-black,
      baseline: square-bullet-baseline,
    ),
    box(
      width: dash-bullet-width, height: dash-bullet-height, fill: monash-black,
      baseline: dash-bullet-baseline,
    ),
  )
  assert.eq(list.marker, expected, message: "unexpected nested list marker contract")
  let at(name) = query(metadata)
    .find(m => type(m.value) == dictionary and m.value.at("anchor", default: none) == name)
    .location().position()
  let bullets = query(metadata)
    .filter(m => type(m.value) == dictionary and "bullet" in m.value)
    .map(m => (kind: m.value.bullet, pos: m.location().position()))
  let checks = (
    ("single", "filled", -square-bullet-size - 0.22 * text.size),
    ("wrap-start", "filled", -square-bullet-size - 0.22 * text.size),
    ("level-1", "filled", -square-bullet-size - 0.22 * text.size),
    ("level-2", "hollow", -square-bullet-size - 0.22 * text.size),
    ("level-3", "dash", -dash-bullet-height - 0.32 * text.size),
    ("level-2-wrap", "hollow", -square-bullet-size - 0.22 * text.size),
  )
  assert.eq(bullets.len(), checks.len(), message: "expected one rendered marker per item")
  for (i, (name, kind, expected-dy)) in checks.enumerate() {
    let bullet = bullets.at(i)
    let line = at(name)
    assert.eq(bullet.kind, kind, message: name + " used wrong marker kind")
    assert.eq(bullet.pos.page, line.page, message: name + " bullet on wrong page")
    assert(bullet.pos.x < line.x, message: name + " bullet not left of text")
    let dy = bullet.pos.y - line.y
    assert(
      calc.abs((dy - expected-dy).pt()) < 0.05,
      message: name + " bullet y-offset mismatch: " + repr((dy, expected-dy)),
    )
  }
  assert(at("wrap-end").y > at("wrap-start").y, message: "wrapped item stayed on one line")
  assert(at("level-2-end").y > at("level-2-wrap").y, message: "nested item stayed on one line")
  assert(at("level-1").x < at("level-2").x, message: "level 2 did not indent")
  assert(at("level-2").x < at("level-3").x, message: "level 3 did not indent")
  assert(bullets.at(2).pos.x < bullets.at(3).pos.x, message: "level 2 bullet did not indent")
  assert(bullets.at(3).pos.x < bullets.at(4).pos.x, message: "level 3 bullet did not indent")
}
