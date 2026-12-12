// Unordered bullet lists use an inline square box aligned on the text baseline
// in both assignment and report modes, without regressing assignment metadata.
#import "@preview/unofficial-monash-report:0.2.0": *
#import "../src/design.typ": square-bullet-size, square-bullet-baseline, zero
#let mode = sys.inputs.at("mode", default: "assignment")
#let mark(name) = [#box(width: zero)#label(name)]
#show: if mode == "report" {
  report.with(title: [Unordered List Markers], author: [\[Your Name\]], date: none)
} else {
  assignment.with(
    title: [Unordered List Markers], author: [\[Your Name\]],
    student-id: [\[Student ID\]], unit: "UNIT0000 Example Unit",
  )
}
#if mode == "report" [= Lists] else [#question(marks: 4)[Check bullet alignment.]]
- #mark("single")Short single-line bullet item with inline code `marker`.
- #mark("wrap-start")Longer bullet item designed to wrap across at least two lines in the
  body column so that we can verify the square marker remains aligned with the first line
  of the paragraph rather than floating at the top edge.#mark("wrap-end")
- #mark("level-1")Outer list item:
  - #mark("level-2")Nested second-level item with $a + b = c$.
    - #mark("level-3")Nested third-level item.
#context {
  let expected = box(
    width: square-bullet-size, height: square-bullet-size, fill: monash-black,
    baseline: square-bullet-baseline,
  )
  assert.eq(list.marker, expected, message: "unexpected list marker")
  let at(name) = locate(label(name)).position()
  assert(at("wrap-end").y > at("wrap-start").y, message: "wrapped item stayed on one line")
  assert(at("level-1").x < at("level-2").x, message: "level 2 did not indent")
  assert(at("level-2").x < at("level-3").x, message: "level 3 did not indent")
}
