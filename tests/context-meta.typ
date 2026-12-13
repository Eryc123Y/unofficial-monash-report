// Contextual document metadata (`short-title`, `author`, `student-id`), live
// per-page `short-title` evaluation, and multi-context headings work cleanly
// without emitting stray footnotes or extra pages.
#import "@preview/unofficial-monash-report:0.2.0": *
#import "../src/sanitize.typ": read-ctx
#let mode = sys.inputs.at("mode", default: "assignment")
#show: if mode == "report" {
  report.with(
    title: [Context Metadata],
    short-title: [Week #context counter(page).display()#footnote[HiddenNote]],
    outline: true,
  )
} else {
  assignment.with(
    title: [Context Metadata],
    short-title: [Week #context counter(page).display()],
    author: [#context [Ada Lovelace]],
    student-id: [#context [12345678]],
  )
}
#heading(level: 1)[#context [Alpha Beta] #context [Gamma Delta]] <two-ctx>
Body text on page 1.
#pagebreak()
End text on page 2.
#context {
  assert.eq(
    read-ctx(locate(<two-ctx>)), ([Alpha Beta], [Gamma Delta]),
    message: "two context blocks in one heading were not captured separately",
  )
  assert.eq(query(footnote).len(), 0, message: "short-title footnote leaked into document")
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
