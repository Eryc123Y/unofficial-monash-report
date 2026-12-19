// Contextual document metadata (`short-title`, `author`, `student-id`), live
// per-page and contextual-math `short-title` evaluation, footnote isolation inside
// `short-title` contexts, and multi-context headings work cleanly without side effects.
#import "@preview/unofficial-monash-report:0.2.0": *
#import "../src/sanitize.typ": read-ctx
#let mode = sys.inputs.at("mode", default: "assignment")
#let variant = sys.inputs.at("variant", default: "default")
#let short-val = if variant == "math-short" {
  [Series $x + #context [1]$]
} else if variant == "fn-short" {
  [Lab #context [Year#footnote[HiddenNote]]]
} else if variant == "boxed-fn" {
  [Lab #context [#box(width: 70pt)[Study#footnote[HiddenNote]]]]
} else if variant == "height-fn" {
  [Lab #context [#box(height: 12pt)[Study#footnote[HiddenNote]]]]
} else if variant == "fixed-fn" {
  [Lab #context [#box(width: 70pt, height: 16pt)[Study#footnote[HiddenNote]]]]
} else if variant == "math-fn" {
  [Series $x + #context [1#footnote[Hidden]]$]
} else if variant == "pow-fn" {
  [Series $x^(#context [2#footnote[HiddenNote]])$]
} else if variant == "frac-fn" {
  [Series $x + frac(#context [2#footnote[HiddenNote]], 3)$]
} else if variant == "sup-fn" {
  [Lab X#super[#context [2#footnote[HiddenNote]]]]
} else if variant == "sub-fn" {
  [Lab X#sub[#context [2#footnote[HiddenNote]]]]
} else if variant == "bold-fn" {
  [Lab *#context [Typography#footnote[HiddenNote]]*]
} else if variant == "rich-fn" {
  [Lab #context [*Page* #counter(page).display()#footnote[HiddenNote]]]
} else if variant == "ital-fn" {
  [Lab #context [_Page_ #counter(page).display()#footnote[HiddenNote]]]
} else if variant == "grid-fn" {
  [Lab #context [#grid([Study#footnote[HiddenNote]])]]
} else if variant == "table-fn" {
  [Lab #context [#table([Study#footnote[HiddenNote]])]]
} else if variant == "stack-fn" {
  [Lab #context [#stack([Study#footnote[HiddenNote]])]]
} else if variant == "box-fn" {
  [Lab #context [#box([Study#footnote[HiddenNote]])]]
} else if variant == "block-fn" {
  [Lab #context [#block([Study#footnote[HiddenNote]])]]
} else if variant == "grid-rows-fn" {
  [Lab #context [#grid(columns: 1, [Alpha], [Beta#footnote[HiddenNote]])]]
} else if variant == "grid-fixed-row-fn" {
  [Lab #context [#grid(columns: 1, rows: (12pt,), [Alpha#footnote[HiddenNote]])]]
} else if variant == "stack-ttb-fn" {
  [Lab #context [#stack(dir: ttb, [Alpha], [Beta#footnote[HiddenNote]])]]
} else if variant == "par-fn" {
  [Lab #context [Alpha#parbreak()Beta#footnote[HiddenNote]]]
} else if variant == "grid-hdr" {
  [Lab #context [#grid(columns: 1, grid.header[Title], [Study])]]
} else if variant == "grid-hdr-fn" {
  [Lab #context [#grid(columns: 1, grid.header[Title], [Study#footnote[HiddenNote]])]]
} else if variant == "grid-ftr-fn" {
  [Lab #context [#grid(columns: 1, [Study], grid.footer[Total#footnote[HiddenNote]])]]
} else if variant == "tbl-hdr" {
  [Lab #context [#table(columns: 1, table.header[Title], [Study])]]
} else if variant == "tbl-hdr-fn" {
  [Lab #context [#table(columns: 1, table.header[Title], [Study#footnote[HiddenNote]])]]
} else if variant == "tbl-ftr-fn" {
  [Lab #context [#table(columns: 1, [Study], table.footer[Total#footnote[HiddenNote]])]]
} else if mode == "report" {
  [Lab #context [Page #counter(page).display()#footnote[HiddenNote]]]
} else {
  [Week #context counter(page).display()]
}
#let has-body-notes = variant in (
  "fn-short", "boxed-fn", "height-fn", "fixed-fn", "math-fn",
  "pow-fn", "frac-fn", "sup-fn", "sub-fn", "bold-fn",
  "rich-fn", "ital-fn", "grid-fn", "table-fn", "stack-fn", "box-fn", "block-fn",
  "grid-rows-fn", "grid-fixed-row-fn", "stack-ttb-fn", "par-fn",
  "grid-hdr-fn", "grid-ftr-fn", "tbl-hdr-fn", "tbl-ftr-fn",
)
#show: if mode == "report" {
  report.with(title: [Context Metadata], short-title: short-val, outline: true)
} else {
  assignment.with(
    title: [Context Metadata], short-title: short-val,
    author: [#context [Ada Lovelace]], student-id: [#context [12345678]],
  )
}
#heading(level: 1)[#context [Alpha Beta] #context [Gamma Delta]] <two-ctx>
Body text on page 1.#if has-body-notes { footnote[BodyNote] }
#pagebreak()
End text on page 2.#if has-body-notes { footnote[EndNote] }
#context {
  assert.eq(
    read-ctx(locate(<two-ctx>)), ([Alpha Beta], [Gamma Delta]),
    message: "two context blocks in one heading were not captured separately",
  )
  let expected-notes = if has-body-notes { 2 } else { 0 }
  assert.eq(
    query(footnote).len(), expected-notes,
    message: "short-title footnote leaked into query(footnote)",
  )
  assert.eq(
    counter(footnote).final(), (expected-notes,),
    message: "short-title footnote corrupted counter(footnote)",
  )
  if mode == "report" {
    assert.eq(here().page(), 4, message: "unexpected extra blank cover page in report mode")
  } else {
    assert.eq(
      read-ctx(("author", 1)), ([Ada Lovelace],),
      message: "assignment author context missing",
    )
    assert.eq(
      read-ctx(("student-id", 1)), ([12345678],),
      message: "assignment student-id context missing",
    )
  }
}
