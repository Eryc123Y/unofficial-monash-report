// Running heads and footers stay on one line, preserve formatting, maths and
// chapter-number spacing when truncated, strip footnotes, labels and counter
// steps through arbitrary wrappers (styled, highlight, etc.), handle raw content
// without crashing, and keep headings after `outline(title: none)`.
#import "@preview/unofficial-monash-report:0.2.0": *
#import "../src/design.typ": number-gap
#import "../src/page.typ": furniture, current-chapter
#import "../src/sanitize.typ": read-ctx, sanitize-head
#import "../src/options.typ": plain
#let mode = sys.inputs.at("mode", default: "assignment")
#let mark(name) = [#box(width: 0pt)#label(name)]
#let hits = counter("head-hits")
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
#heading(level: 1)[#text(fill: red)[*Styled* <styled-tag>] and #text(fill: blue)[Outer]
  <outer-styled> with #box[Boxed] <boxed-tag> and #highlight[Note#footnote[Fourth note.]] plus
  #hits.step() and $x #hits.step() + y#footnote[Fifth math note.]$ with #raw("W" * 60) trailing]
See #link(<styled-tag>)[inner], #link(<outer-styled>)[outer], and #link(<boxed-tag>)[boxed].
#pagebreak()
= Addendum to @short-chap #context [Year 2026] <ctx-addendum>
Heading with cross-reference and contextual display text.
#pagebreak()
#heading(level: 1)[Context #context [Year] <ctx-outer> and #context [*In* <ctx-inner>] plus
  #context [Step #hits.step()] and #context [Note#footnote[Sixth context note.]]]
See #link(<ctx-outer>)[ctx outer] and #link(<ctx-inner>)[ctx inner].
#pagebreak()
#heading(level: 1)[Root $sqrt(x#footnote[Seventh root note.])$ and
  #ref(<short-chap>, supplement: [Section#footnote[Eighth ref note.]])]
Heading with radical footnote and ref supplement footnote.
#pagebreak()
= Binom $binom(n, k#footnote[Ninth binom note.])$
Heading with binomial footnote.
#pagebreak()
= #text(fill: red)[See @short-chap and #context [TAG42]] <ctx-ref-head>
Styled heading with ref and context.
#pagebreak()
= See #ref(<short-chap>, supplement: [Sec #context [REFCTX]]) <ref-ctx-head>
Ref supplement with context.
#pagebreak()
= #text(fill: red)[#context [A #context [B]]] <nested-ctx-head>
Nested context in styled heading.
#pagebreak()
= Value #context [$x^2 + y$ and "quote"] <ctx-math-head>
Contextual maths and smartquotes.
#pagebreak()
#let lx = [X <xl>]
= Sum $#lx + y$ <inner-lbl-head>
Labeled math leaf.
#pagebreak()
= Formula $x + #context [1]$ Endtag <ctx-formula-head>
Contextual term inside math.
#pagebreak()
= Formula #context [$a + #context [2]$] Endtag <ctx-nested-math>
Nested contextual term inside contextual math.
#pagebreak()
= Expression $a + #context math.frac([1], [2])$ <ctx-frac-head>
Contextual fraction preserves stacked math structure in contents and headers.
#pagebreak()
= Under $x + #context math.underparen([abc])$ <ctx-under-head>
Contextual underparen stays attached in contents and headers.
#pagebreak()
= Result #context [$ a = 1 $] <ctx-eqblock>
Contextual display equation renders inline and unnumbered in contents and headers.
$ b = 2 $ <fn-sup-eq>
Function supplement ref: #ref(<fn-sup-eq>, supplement: target => [Eq.]).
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
  // Footnote numbering, context blocks, ref supplements, and math steps never replay.
  assert.eq(counter(footnote).final(), (9,), message: "footnote counter corrupted")
  assert.eq(query(footnote).len(), 9, message: "duplicate footnote created")
  assert.eq(hits.final().first(), 3, message: "counter replayed in running head or contents")
  assert.eq(query(<styled-tag>).len(), 1, message: "inner styled heading label duplicated")
  assert.eq(query(<outer-styled>).len(), 1, message: "outer styled heading label duplicated")
  assert.eq(query(<boxed-tag>).len(), 1, message: "boxed heading label duplicated")
  assert.eq(query(<ctx-outer>).len(), 1, message: "outer context heading label duplicated")
  assert.eq(query(<ctx-inner>).len(), 1, message: "inner context heading label duplicated")
  assert.eq(query(<xl>).len(), 1, message: "inner math leaf label duplicated")
  assert.eq(
    read-ctx(locate(<ctx-addendum>)), ([Year 2026],),
    message: "context heading display text was not captured",
  )
  assert.eq(
    read-ctx(locate(<ctx-ref-head>)), ([TAG42],),
    message: "styled heading ref corrupted context capture",
  )
  assert.eq(
    read-ctx(locate(<ref-ctx-head>)), ([REFCTX],),
    message: "ref supplement context capture duplicated or missing",
  )
  let nested = read-ctx(locate(<nested-ctx-head>))
  assert.eq(nested.len(), 1, message: "nested context created extra slots")
  assert.eq(
    plain(nested.first()), "A B",
    message: "nested context capture duplicated inner text: " + repr(nested),
  )
  let cm = read-ctx(locate(<ctx-math-head>)).first()
  assert(repr(cm).contains("equation("), message: "contextual math dropped: " + repr(cm))
  assert(repr(cm).contains("smartquote("), message: "contextual smartquote dropped: " + repr(cm))
  let il = sanitize-head(query(<inner-lbl-head>).first().body)
  assert(repr(il).contains("[X]"), message: "labeled math leaf dropped: " + repr(il))
  assert.eq(
    read-ctx(locate(<ctx-formula-head>)), ([1],),
    message: "contextual term inside math dropped",
  )
  let nm = read-ctx(locate(<ctx-nested-math>)).first()
  assert(repr(nm).contains("[2]"), message: "nested contextual math dropped term: " + repr(nm))
  let cf = read-ctx(locate(<ctx-frac-head>)).first()
  assert(repr(cf).contains("frac("), message: "contextual fraction flattened: " + repr(cf))
  let cu = read-ctx(locate(<ctx-under-head>)).first()
  assert(repr(cu).contains("underparen("), message: "contextual underparen lost: " + repr(cu))
  assert.eq(
    counter(math.equation).at(locate(<fn-sup-eq>)).first(), 2,
    message: "contextual display equation incremented equation counter in header or contents",
  )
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
// Probe that the truncated running head keeps the 12pt number-gap, emph, maths, and roots.
#let probed = [
  #show emph: it => { metadata((head-probe: "emph")); it }
  #show math.equation: it => { metadata((head-probe: "math")); it }
  #show math.root: it => { metadata((head-probe: "root")); it }
  #show math.binom: it => { metadata((head-probe: "binom")); it }
  #context furniture(
    (heading-font: text.font),
    [#metadata((head-probe: "title-start"))A Long _Heuristic_ Heading with
      $sqrt(x#footnote[Probe note.])$ and $binom(n, k#footnote[B.])$ and $O(n log n)$ Trailing],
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
  assert("root" in kinds, message: "math.root was stripped from sanitized running head")
  assert("binom" in kinds, message: "math.binom was stripped from sanitized running head")
  let pos(kind) = probes.find(m => m.value.head-probe == kind).location().position()
  let gap = pos("title-start").x - pos("num-end").x
  assert(
    calc.abs((gap - number-gap).pt()) < 0.5,
    message: "chapter-number gap collapsed in truncated head: " + repr((gap, number-gap)),
  )
}
#lorem(400)
