// The report cover keeps the unit, title, subtitle and author details apart when
// they are long, compacts a long author table onto page 1 when readable, matches
// field-size on normal covers, and flows cleanly onto page 2 for extreme lists.
#import "@preview/unofficial-monash-report:0.2.0": *
#import "../src/design.typ": field-size, group-gap
#let variant = sys.inputs.at("variant", default: "compact")
#let mark(name) = [#box(width: 0pt)#label(name)]
#let count = if variant == "normal" { 3 } else if variant == "extreme" { 24 } else { 8 }
#show: report.with(
  font-size: if variant == "normal" { 14pt } else { 11pt },
  title: [#mark("title-start")An Empirical Study of Heuristic Search Algorithms for
    Large-Scale Multi-Robot Warehouse Routing Under Uncertainty#mark("title-end")],
  unit: [FIT3162 Computer Science Project and a Very Long Unit Name That Goes On and On
    Past One Line of the Cover, and Then On Past a Second Line of the Cover As Well
    #mark("unit-end")],
  labels: (author: [#mark("table-top")Author]),
  subtitle: [A subtitle that is also rather long and will need to wrap onto a second line
    of the cover page#mark("subtitle-end")],
  authors: range(count).map(i => (
    name: [
      #if i == 0 {
        mark("authors-start")
        context metadata((author-cell-size: text.size.pt()))
      }Author Number #i
    ],
    student-id: "1234567" + str(i),
    contribution: "Did part " + str(i) + " of the work and wrote it up",
  )),
  supervisor: [#mark("fields-start")Dr Someone], date: "1 November 2026", word-count: 5000,
  faculty: "Faculty of Information Technology", semester: "Semester 2, 2026",
  doc-type: [Final Report#mark("doc-type-end")],
)
Body text.
#context {
  let at(name) = query(label(name)).first().location().position()
  let before(a, b) = assert(
    at(a).page < at(b).page or at(a).page == at(b).page and at(a).y < at(b).y,
    message: a + " must come before " + b + ": " + repr((at(a), at(b))),
  )
  let gap(a, b) = at(b).y - at(a).y
  assert(gap("unit-end", "title-start") >= 12pt, message: "unit runs into the title")
  before("title-end", "subtitle-end")
  before("subtitle-end", "doc-type-end")
  assert(
    at("doc-type-end").page < at("table-top").page or gap("doc-type-end", "table-top") >= group-gap,
    message: "author table runs into the title block",
  )
  before("table-top", "authors-start")
  before("authors-start", "fields-start")
  let sizes = query(metadata)
    .filter(m => type(m.value) == dictionary and "author-cell-size" in m.value)
    .map(m => m.value.author-cell-size)
  assert(sizes.len() > 0, message: "missing author cell size probe")
  if variant == "normal" {
    assert.eq(at("fields-start").page, 1, message: "normal group cover must fit on page 1")
    assert(
      calc.abs(sizes.last() - field-size.pt()) < 0.05,
      message: "normal cover author table must match field-size: " + repr(sizes.last()),
    )
  } else if variant == "compact" {
    assert.eq(at("fields-start").page, 1, message: "8-author cover should compact onto page 1")
    assert(sizes.last() < field-size.pt(), message: "expected compacted author table size")
    assert(
      at("fields-start").y < page.height - page.margin.bottom,
      message: "cover fields collided with bottom margin/band",
    )
  } else if variant == "extreme" {
    assert(at("fields-start").page >= 2, message: "24-author cover should flow cleanly to page 2")
  }
}
