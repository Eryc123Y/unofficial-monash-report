// The report cover keeps the unit, title, subtitle and author details apart when
// they are long, compacts a long author table onto page 1 when readable (keeping
// text >= 8.4pt even with long unbreakable contributions), matches field-size on
// normal covers, and paginates extreme author lists cleanly with no row overlap.
#import "@preview/unofficial-monash-report:0.2.0": *
#import "../src/design.typ": field-size, cover-table-min-scale, group-gap
#let variant = sys.inputs.at("variant", default: "compact")
#let mark(name) = [#box(width: 0pt)#label(name)]
#let min-size = (field-size * cover-table-min-scale).pt()
#let authors = if variant in ("long-token", "small-font") {
  (
    (
      name: [#mark("authors-start")#context metadata((author-cell-size: text.size.pt()))A],
      student-id: "12345678",
      contribution: [
        #mark("contrib-top")#("W" * (if variant == "small-font" { 13 } else { 45 }))
        #mark("contrib-end")
      ],
    ),
    (
      name: [B],
      student-id: "87654321",
      contribution: [#mark("hyph-top")#("W" * 13 + "-ABC")#mark("hyph-end")],
    ),
    (
      name: [C],
      student-id: "11223344",
      contribution: [#mark("fn-top")#("W" * 13)#footnote[Cover note.]#mark("fn-end")],
    ),
    (
      name: [D],
      student-id: "55667788",
      contribution: [#mark("styled-top")WWWWWWW#strong[WWWWWW]#mark("styled-end")],
    ),
  )
} else {
  let count = if variant == "normal" { 3 } else if variant == "extreme" { 60 } else { 8 }
  range(count).map(i => (
    name: [
      #if i == 0 {
        mark("authors-start")
        context metadata((author-cell-size: text.size.pt()))
      }
      #metadata((author-row: i))Author Number #i
    ],
    student-id: "1234567" + str(i),
    contribution: if variant == "extreme" { "W" * 20 } else {
      "Did part " + str(i) + " of the work and wrote it up"
    },
  ))
}
#show: report.with(
  font-size: if variant == "normal" { 14pt } else if variant == "small-font" { 8pt } else { 11pt },
  title: [#mark("title-start")An Empirical Study of Heuristic Search Algorithms for
    Large-Scale Multi-Robot Warehouse Routing Under Uncertainty#mark("title-end")],
  unit: [FIT3162 Computer Science Project and a Very Long Unit Name That Goes On and On
    Past One Line of the Cover, and Then On Past a Second Line of the Cover As Well
    #mark("unit-end")],
  labels: (author: [#mark("table-top")Author]),
  subtitle: [A subtitle that is also rather long and will need to wrap onto a second line
    of the cover page#mark("subtitle-end")],
  authors: authors,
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
  assert(
    sizes.last() >= min-size - 0.05,
    message: "cover author table shrank below 8.4pt floor: " + repr(sizes.last()),
  )
  if variant == "normal" {
    assert.eq(at("fields-start").page, 1, message: "normal group cover must fit on page 1")
    assert(
      calc.abs(sizes.last() - field-size.pt()) < 0.05,
      message: "normal cover author table must match field-size: " + repr(sizes.last()),
    )
  } else if variant in ("long-token", "small-font") {
    assert.eq(at("fields-start").page, 1, message: "long-token cover must fit on page 1")
    assert(
      at("contrib-end").x <= page.width - page.margin.right + 0.5pt,
      message: "long cover contribution overflowed right margin",
    )
    assert(
      at("contrib-end").y > at("contrib-top").y + 10pt,
      message: "cover contribution did not wrap at 12pt",
    )
    assert(
      at("hyph-end").x <= page.width - page.margin.right + 0.5pt,
      message: "hyphenated cover contribution overflowed right margin",
    )
    assert(
      at("hyph-end").y > at("hyph-top").y + 18pt,
      message: "W*13-ABC did not break its overlong first segment across lines",
    )
    assert(
      at("fn-end").x <= page.width - page.margin.right + 0.5pt,
      message: "cover contribution with footnote overflowed right margin",
    )
    assert(
      at("fn-end").y > at("fn-top").y + 10pt,
      message: "W*13 with footnote did not wrap at 12pt",
    )
    assert(
      at("styled-end").x <= page.width - page.margin.right + 0.5pt,
      message: "adjacent styled cover contribution overflowed right margin",
    )
    assert(
      at("styled-end").y > at("styled-top").y + 10pt,
      message: "adjacent styled cover contribution did not wrap at 12pt",
    )
  } else if variant == "compact" {
    assert.eq(at("fields-start").page, 1, message: "8-author cover should compact onto page 1")
    assert(sizes.last() < field-size.pt(), message: "expected compacted author table size")
    assert(
      at("fields-start").y < page.height - page.margin.bottom,
      message: "cover fields collided with bottom margin/band",
    )
  } else if variant == "extreme" {
    assert(at("fields-start").page >= 2, message: "60-author cover should flow across pages")
    let rows = query(metadata)
      .filter(m => type(m.value) == dictionary and "author-row" in m.value)
      .map(m => (r: m.value.author-row, p: m.location().page(), y: m.location().position().y))
    assert.eq(rows.len(), 60, message: "missing extreme cover author rows")
    for i in range(1, rows.len()) {
      let prev = rows.at(i - 1)
      let curr = rows.at(i)
      assert(
        curr.p > prev.p or (curr.p == prev.p and curr.y > prev.y + 1pt),
        message: "extreme cover author rows overlapped at row " + str(i),
      )
    }
  }
}
