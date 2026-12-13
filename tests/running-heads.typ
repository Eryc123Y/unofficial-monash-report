// Running heads and footers stay on one line, preserve formatting, maths and
// chapter-number spacing when truncated, strip footnotes/labels safely, handle
// raw content without crashing, and keep headings after `outline(title: none)`.
#import "@preview/unofficial-monash-report:0.2.0": *
#import "../src/design.typ": number-gap
#import "../src/page.typ": furniture, current-chapter
#let mode = sys.inputs.at("mode", default: "assignment")
#let mark(name) = [#box(width: 0pt)#label(name)]
#let long-title = [
  An Empirical Study of _Heuristic_ Search Algorithms \ for Large-Scale Multi-Robot Warehouse
  Routing with $O(V + E log V)$ Bounds
]
#let opts = (
  title: long-title, author: "A Very Long Author Name That Keeps Going", student-id: "12345678",
  unit: "FIT3162 Computer Science Project",
)
#show: if mode == "report" { report.with(..opts, outline: true) } else {
  assignment.with(..opts)
}
#outline(title: [List of Figures], target: figure.where(kind: image))
#metadata(none) <before-chapters>
Text before the first chapter.#footnote[First note before chapters.]
#pagebreak()
#outline(title: none, target: figure.where(kind: table))
#heading(level: 1, outlined: false, numbering: none)[Notation] <notation-head>
#mark("notation-body")Unoutlined heading after a titleless outline.
#metadata(none) <after-unoutlined>
#pagebreak()
= Short Chapter#footnote[Second note inside a chapter heading.] <short-chap>
#mark("short-body")Short chapter body text.#footnote[Third note in body.]
#pagebreak()
#heading(level: 1)[*Strong* <labeled-strong> and #raw("W" * 60) with trailing words]
Labeled strong and raw heading body text.
#pagebreak()
#heading(level: 1)[
  A Very Long Chapter on _Heuristic_ Search with $O(V + E log V)$ and *Weighted* Bounds That
  Continues Past Seventy Characters
] <chap-start>
#mark("chap-body")Chapter body text.
#metadata(none) <in-chapter>
#context {
  let o = (heading-font: text.font)
  let width = 400pt
  let one = measure(block(width: width, furniture(o, [Left], [Right]))).height
  for (left, right) in (
    (lorem(30), [1]), ([Short], lorem(30)), (lorem(30), lorem(30)),
    (raw("W" * 140), [Short]), ([*Strong* <tmp-lbl> #lorem(20)], [Short]),
  ) {
    let height = measure(block(width: width, furniture(o, left, right))).height
    assert.eq(height, one, message: "text furniture wrapped: " + repr((height, one)))
  }
  let math-ref = measure(block(width: width, furniture(o, [$O(n log n)$], [Right]))).height
  for (left, right) in (
    (long-title, long-title),
    ([A Very Long _Heuristic_ Chapter with $O(n log n)$ and *Extra* Words Beyond Fit], [Short]),
  ) {
    let height = measure(
      block(width: width, furniture(o, left, right, left-prefix: [1#h(number-gap)])),
    ).height
    assert(height <= math-ref + 0.5pt, message: "math head wrapped: " + repr((height, math-ref)))
  }
  // Footnote numbering must remain strictly 1, 2, 3 (never corrupted by running heads).
  assert.eq(counter(footnote).final(), (3,), message: "footnote counter corrupted by running head")
  assert.eq(query(footnote).len(), 3, message: "duplicate footnote created in running head")
  // Label inside heading body stays unique (stripped from running head).
  assert.eq(query(<labeled-strong>).len(), 1, message: "heading label duplicated in running head")
  if mode == "report" {
    assert.eq(current-chapter(locate(<before-chapters>)), none)
    assert.eq(current-chapter(locate(<after-unoutlined>)).body, [Notation])
    assert.eq(
      current-chapter(locate(<in-chapter>)).body,
      query(heading.where(level: 1)).last().body,
    )
    let gap-notation = locate(<notation-body>).position().y - locate(<notation-head>).position().y
    let gap-short = locate(<short-body>).position().y - locate(<short-chap>).position().y
    assert(
      calc.abs((gap-notation - gap-short).pt()) < 0.2,
      message: "unoutlined heading spacing mismatch: " + repr((gap-notation, gap-short)),
    )
  }
}
// Probe that the truncated running head keeps the 12pt number-gap, emph, and maths.
#let probed = [
  #show emph: it => { metadata((head-probe: "emph")); it }
  #show math.equation: it => { metadata((head-probe: "math")); it }
  #context furniture(
    (heading-font: text.font),
    [#metadata((head-probe: "title-start"))A Long _Heuristic_ Heading with $O(n log n)$ and Many
      Trailing Words So Truncation Triggers Here],
    [Short],
    left-prefix: [1#metadata((head-probe: "num-end"))#h(number-gap)],
  )
]
#block(width: 300pt, probed)
#context {
  let probes = query(metadata)
    .filter(m => type(m.value) == dictionary and "head-probe" in m.value)
  let kinds = probes.map(m => m.value.head-probe)
  assert("emph" in kinds, message: "emph was stripped from truncated running head")
  assert("math" in kinds, message: "maths was stripped from truncated running head")
  let pos(kind) = probes.find(m => m.value.head-probe == kind).location().position()
  let gap = pos("title-start").x - pos("num-end").x
  assert(
    calc.abs((gap - number-gap).pt()) < 0.5,
    message: "chapter-number gap collapsed in truncated head: " + repr((gap, number-gap)),
  )
}
#lorem(400)
