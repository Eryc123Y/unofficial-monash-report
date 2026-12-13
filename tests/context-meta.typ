// Contextual document metadata (`short-title`, `author`, `student-id`) and
// multi-context headings resolve cleanly in headers, footers, and contents.
#import "@preview/unofficial-monash-report:0.2.0": *
#import "../src/sanitize.typ": read-ctx
#let mode = sys.inputs.at("mode", default: "assignment")
#show: if mode == "report" {
  report.with(title: [Context Metadata], short-title: [Lab #context [2026]], outline: true)
} else {
  assignment.with(
    title: [Context Metadata],
    short-title: [#context [Course 2026]],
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
  if mode == "report" {
    assert.eq(read-ctx("short-title"), ([2026],), message: "report short-title context missing")
  } else {
    assert.eq(
      read-ctx("short-title"), ([Course 2026],),
      message: "assignment short-title context missing",
    )
    assert.eq(read-ctx("author"), ([Ada Lovelace],), message: "assignment author context missing")
    assert.eq(read-ctx("student-id"), ([12345678],), message: "assignment student-id missing")
  }
}
