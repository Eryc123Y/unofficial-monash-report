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
} else if variant == "math-fn" {
  [Series $x + #context [1#footnote[Hidden]]$]
} else if variant == "bold-fn" {
  [Lab *#context [Typography#footnote[HiddenNote]]*]
} else if mode == "report" {
  [Week #context counter(page).display()#footnote[HiddenNote]]
} else {
  [Week #context counter(page).display()]
}
#let has-body-notes = variant in ("fn-short", "boxed-fn", "math-fn", "bold-fn")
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
