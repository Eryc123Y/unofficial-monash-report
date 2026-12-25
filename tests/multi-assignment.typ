// Multiple template invocations in one document suppress running headers on each
// invocation's title page and keep contextual author and student-id captures isolated.
#import "@preview/unofficial-monash-report:0.2.1": *
#import "../src/page.typ": title-pages, assignment-instance
#import "../src/sanitize.typ": read-ctx
#assignment(
  title: [One], short-title: [Team #context [Lemon]],
  author: [#context [Anna]], student-id: [#context [11111111]],
)[Body #pagebreak() Acont]
#pagebreak()
#assignment(
  title: [Two], short-title: [Team #context [Berry]],
  author: [#context [Bella]], student-id: [#context [22222222]],
)[
  Body
  #pagebreak()
  Bcont
  #context {
    assert.eq(title-pages(), (1, 3), message: "expected title-page markers on pages 1 and 3")
    assert.eq(assignment-instance(here()), 2, message: "expected second assignment instance")
    assert.eq(read-ctx(("author", 1)), ([Anna],), message: "first instance author lost")
    assert.eq(read-ctx(("author", 2)), ([Bella],), message: "second instance author collided")
    assert.eq(read-ctx(("student-id", 1)), ([11111111],), message: "first student-id lost")
    assert.eq(read-ctx(("student-id", 2)), ([22222222],), message: "second student-id collided")
  }
]
