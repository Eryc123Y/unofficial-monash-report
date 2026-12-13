// Tables wrap normal text ragged, break unbreakable tokens inside auto/fr cells
// without overflowing or breaking multi-page pagination, keep CJK at full size,
// handle colspan/rowspan/raw/labels safely, and honour align overrides.
#import "@preview/unofficial-monash-report:0.2.0": *
#import "../src/design.typ": test-wide-width, label-size, zero
#let mode = sys.inputs.at("mode", default: "assignment")
#show: if mode == "report" { report.with(title: [Tables]) } else {
  assignment.with(title: [Tables])
}
#let mark(name) = [#box(width: zero)#label(name)]
#table(
  columns: 2, table.header[Name][Description],
  [#mark("wrap-top")alpha], [#lorem(60)],
  [#mark("wrap-bottom")beta], [short#mark("wrap-right")],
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
// M1a: unbreakable col 1 + wrapping col 2 must not overlap or overflow.
#table(
  columns: 2, table.header[Token][Notes],
  [#mark("m1-c1-start")#("W" * 50)#mark("m1-c1-end")], [#mark("m1-c2-start")#lorem(40)],
)
// M1b: omitted columns defaults to a single auto column and stays in bounds.
#table([#mark("omit-start")#("W" * 60)#mark("omit-end")])
// B2: colspan >= 2 starting at col >= 1 and rowspan with no/short column-gutter.
#table(
  columns: 3,
  table.cell(rowspan: 2)[Row], table.cell(colspan: 2)[Spanned#mark("span-end")],
  [A], [B],
)
#table(columns: 3, column-gutter: (4pt,), [X], table.cell(colspan: 2)[Short gutter])
// B3 & B4: inline raw without explicit block field, long raw, and labeled inline wrapper.
#table(columns: 2, [#raw("abc")], [A *Test* <cell-label> B])
#table(columns: 2, [#raw("W" * 60)#mark("raw-end")], [X])
// M2: CJK wraps natively at full font size; "1/"*100 and NBSP wrap in bounds.
#table(
  columns: 2, table.header[CJK][Tag],
  [#mark("cjk-top")#context metadata((cjk-size: text.size.pt()))#("汉字" * 80)#mark("cjk-end")],
  [X#mark("cjk-x")],
)
#table(columns: 2, [#("1/" * 100)#mark("slash-end")], [X#mark("slash-x")])
#table(columns: 2, [#("abc\u{00a0}" * 60)#mark("nbsp-end")], [X#mark("nbsp-x")])
// Fractional columns with an ultra-long unbreakable token stay in bounds.
#table(
  columns: (1fr, 1fr), table.header[Key][Token],
  [id], [#("W" * 54)#mark("fr-end")],
)
// Default alignment is left for col 0 and right for later cols; explicit align overrides it.
#table(columns: (1fr, 1fr), table.header[Metric][Notes], [Alpha], [x#mark("default-col2")])
#table(
  columns: (1fr, 1fr), align: (left, left), table.header[Metric][Notes],
  [Alpha], [x#mark("left-col2")],
)
#[
  #set table(align: left)
  #table(columns: (1fr, 1fr), table.header[Metric][Notes], [Alpha], [x#mark("set-left-col2")])
]
// B1: 120-row multi-page table with unbreakable tokens and footer paginates natively.
#figure(
  table(
    columns: (auto, 1fr), table.header[Row][Token],
    ..range(120).map(i => ([#metadata((mp-row: i))#i], [#("W" * 54)])).flatten(),
    table.footer[End][120 rows],
  ),
  caption: [Multi-page table with long tokens.#mark("mp-cap")],
)
#context {
  let at(name) = locate(label(name)).position()
  for prefix in ("wrap", "figure") {
    let height = at(prefix + "-bottom").y - at(prefix + "-top").y
    assert(height > 40pt, message: prefix + " table was shrunk: " + repr(height))
  }
  let left-edge = page.margin.left
  let right-edge = page.width - page.margin.right
  for name in (
    "wrap-right", "wide-left", "wide-right", "m1-c1-start", "m1-c1-end", "omit-start",
    "omit-end", "span-end", "raw-end", "cjk-end", "cjk-x", "slash-end", "slash-x",
    "nbsp-end", "nbsp-x", "fr-end",
  ) {
    let x = at(name).x
    assert(x >= left-edge - 0.5pt, message: name + " overflows left margin: " + repr(x))
    assert(x <= right-edge + 0.5pt, message: name + " overflows right margin: " + repr(x))
  }
  assert(
    at("m1-c1-end").x < at("m1-c2-start").x,
    message: "col 1 overlapped col 2: " + repr((at("m1-c1-end"), at("m1-c2-start"))),
  )
  let cjk-size = query(metadata)
    .find(m => type(m.value) == dictionary and "cjk-size" in m.value).value.cjk-size
  assert(
    calc.abs(cjk-size - label-size.pt()) < 0.1,
    message: "CJK table was shrunk: " + repr(cjk-size),
  )
  assert(
    at("cjk-end").y > at("cjk-top").y + 20pt,
    message: "CJK cell did not wrap across lines",
  )
  assert(
    at("left-col2").x + 100pt < at("default-col2").x,
    message: "explicit table align override did not left-align second column",
  )
  assert(
    calc.abs((at("set-left-col2").x - at("left-col2").x).pt()) < 0.5,
    message: "set table(align: left) did not left-align second column",
  )
  let rows = query(metadata)
    .filter(m => type(m.value) == dictionary and "mp-row" in m.value)
    .map(m => (r: m.value.mp-row, p: m.location().page(), y: m.location().position().y))
  assert.eq(rows.len(), 120, message: "missing multi-page table rows")
  assert.eq(at("mp-cap").page, rows.first().p, message: "caption orphaned from first row")
  assert(rows.last().p > rows.first().p, message: "120-row table did not break across pages")
  for i in range(1, rows.len()) {
    let prev = rows.at(i - 1)
    let curr = rows.at(i)
    assert(
      curr.p > prev.p or (curr.p == prev.p and curr.y > prev.y + 1pt),
      message: "multi-page table rows overlapped at row " + str(i),
    )
  }
}
