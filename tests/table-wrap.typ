// Long cell text wraps ragged at the column width; tables whose fixed columns or
// unbreakable auto/fr tokens exceed the text width shrink cleanly; align overrides work.
#import "@preview/unofficial-monash-report:0.2.0": *
#import "../src/design.typ": test-wide-width, zero
#let mode = sys.inputs.at("mode", default: "assignment")
#show: if mode == "report" { report.with(title: [Tables]) } else {
  assignment.with(title: [Tables])
}
#let mark(name) = [#box(width: zero)#label(name)]
#let long-token = "SuperLongUnbreakableToken_" * 4
#table(
  columns: 2, table.header[Name][Description],
  [#mark("wrap-top")alpha], [#lorem(60)],
  [#mark("wrap-bottom")beta], [short#mark("wrap-right")],
  // Wrapped cells are set ragged, not justified.
  [#context assert.eq(par.justify, false)], [],
)
#figure(
  table(
    columns: 2, table.header[Name][Description],
    [#mark("figure-top")alpha], [#lorem(60)], [#mark("figure-bottom")beta], [short],
  ),
  caption: [Wrapping text in a figure.],
)
// Fixed widths wider than the text column still shrink to fit.
#table(
  columns: (test-wide-width / 2, test-wide-width / 2),
  [#mark("wide-left")Left], [Right#mark("wide-right")],
)
// Auto columns with an ultra-long unbreakable token shrink cleanly instead of overflowing.
#table(
  columns: 2, table.header[Key][Token],
  [id], [#long-token#mark("auto-unbreak-right")],
)
// Fractional columns with an ultra-long unbreakable token also shrink cleanly.
#table(
  columns: (1fr, 1fr), table.header[Key][Token],
  [id], [#long-token#mark("fr-unbreak-right")],
)
// Default alignment is left for col 0 and right for later cols; explicit align overrides it.
#table(
  columns: (1fr, 1fr), table.header[Metric][Notes],
  [Alpha], [x#mark("default-col2")],
)
#table(
  columns: (1fr, 1fr), align: (left, left), table.header[Metric][Notes],
  [Alpha], [x#mark("left-col2")],
)
#[
  #set table(align: left)
  #table(
    columns: (1fr, 1fr), table.header[Metric][Notes],
    [Alpha], [x#mark("set-left-col2")],
  )
]
#context {
  let at(name) = locate(label(name)).position()
  // A row of 60 words wraps to several lines at body text size.
  for prefix in ("wrap", "figure") {
    let height = at(prefix + "-bottom").y - at(prefix + "-top").y
    assert(height > 40pt, message: prefix + " table was shrunk: " + repr(height))
  }
  let right-edge = page.width - page.margin.right
  for name in ("wrap-right", "wide-right", "auto-unbreak-right", "fr-unbreak-right") {
    assert(at(name).x <= right-edge + 0.5pt, message: name + " overflows right margin")
  }
  assert(
    at("left-col2").x + 100pt < at("default-col2").x,
    message: "explicit table align override did not left-align second column",
  )
  assert(
    calc.abs((at("set-left-col2").x - at("left-col2").x).pt()) < 0.5,
    message: "set table(align: left) did not left-align second column",
  )
}
