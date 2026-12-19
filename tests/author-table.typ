// Report author tables and cover/header metadata omit empty or whitespace-only
// fields (including styled whitespace, non-breaking spaces, and h-spacing) while
// preserving visible childless containers such as a filled grid.
#import "@preview/unofficial-monash-report:0.2.0": *
#import "../src/options.typ": blank, present
#let variant = sys.inputs.at("variant", default: "no-ids")
#let groups = (
  no-ids: (
    (name: [\[Author 1\]], contribution: [Problem formulation and literature review]),
    (name: [\[Author 2\]], student-id: none, contribution: [Implementation and experiments]),
    (name: [\[Author 3\]], student-id: "   ", contribution: [Analysis and documentation]),
    (name: [\[Author 4\]], student-id: [ ], contribution: [Evaluation and writing]),
  ),
  whitespace-all: (
    (name: [\[Author 1\]], student-id: "   ", contribution: " \t "),
    (name: [\[Author 2\]], student-id: [ ], contribution: [#"  \n  "]),
    (name: [\[Author 3\]], student-id: text(fill: monash-black)[   ], contribution: none),
  ),
  styled-blank: (
    (name: [\[Author 1\]], student-id: strong[ ], contribution: [~]),
    (name: [\[Author 2\]], student-id: emph[ ], contribution: h(1em)),
    (name: [\[Author 3\]], student-id: [#h(2pt)~], contribution: strong[#emph[ ]]),
  ),
  names-only: (
    (name: [\[Author 1\]]),
    (name: [\[Author 2\]], student-id: none, contribution: []),
  ),
  mixed-ids: (
    (name: [\[Author 1\]], student-id: [\[Student ID\]], contribution: "   "),
    (name: [\[Author 2\]], student-id: none),
    (name: [\[Author 3\]], student-id: "   "),
    (name: [\[Author 4\]]),
  ),
)
#let red-swatch = grid(columns: (50pt,), rows: (20pt,), fill: red)
#assert(blank(strong[ ]))
#assert(blank(emph[ ]))
#assert(blank([~]))
#assert(blank(h(1em)))
#assert(present(red-swatch))
#show: body => {
  show regex(".+"): it => { metadata((printed: it.text)); it }
  if variant == "single-whitespace" {
    report(
      title: [Single Author Cover Metadata],
      subtitle: [Regression test for whitespace-only optional fields],
      unit: "UNIT0000 · Example Unit",
      doc-type: [Technical Report],
      author: [\[Your Name\]],
      student-id: "   ",
      supervisor: [ ],
      date: datetime(year: 2026, month: 11, day: 13),
      outline: false,
      body,
    )
  } else if variant == "visible-container" {
    report(
      title: [Visible Container Metadata],
      unit: "UNIT0000 · Example Unit",
      author: red-swatch,
      student-id: strong[ ],
      supervisor: [~],
      outline: false,
      body,
    )
  } else if variant == "assignment-whitespace" {
    assignment(
      title: [Assignment Metadata With Blank Fields],
      short-title: [Assignment Metadata],
      author: [\[Your Name\]],
      student-id: strong[ ],
      tutor: [~],
      info: (emph[ ], h(1em)),
      unit: "UNIT0000 Example Unit",
      body,
    )
  } else if variant == "assignment-only-blank-id" {
    assignment(
      title: [Assignment Running Head Guard],
      short-title: [Assignment Guard],
      author: emph[ ],
      student-id: [~],
      unit: "UNIT0000 Example Unit",
      body,
    )
  } else {
    report(
      title: [Group Report Cover Table],
      subtitle: [Regression test for cover author columns],
      unit: "UNIT0000 · Example Unit",
      doc-type: [Technical Report],
      authors: groups.at(variant),
      supervisor: [\[Supervisor Name\]],
      date: datetime(year: 2026, month: 11, day: 13),
      outline: false,
      body,
    )
  }
}
#if variant.starts-with("assignment-") [
  First page body.
  #pagebreak()
  Second page body to exercise the running head.
] else [
  = Overview
  Cover metadata regression body.
]
#context {
  let printed = query(metadata).filter(it => type(it.value) == dictionary)
    .filter(it => it.value.keys() == ("printed",)).map(it => it.value.printed).join(" ")
    .replace(regex("\\s+"), " ")
  if variant == "single-whitespace" {
    assert(printed.contains("Author") and printed.contains("[Your Name]"))
    assert(not printed.contains("Student ID"), message: "blank Student ID row appeared")
    assert(not printed.contains("Supervisor"), message: "blank Supervisor row appeared")
  } else if variant == "visible-container" {
    assert(printed.contains("Author"), message: "visible grid author was wrongly dropped")
    assert(not printed.contains("Student ID"), message: "styled blank Student ID appeared")
    assert(not printed.contains("Supervisor"), message: "tilde blank Supervisor appeared")
  } else if variant == "assignment-whitespace" {
    assert(printed.contains("[Your Name]"))
    assert(not printed.contains("·"), message: "stray byline separator appeared")
    assert(not printed.contains("("), message: "stray running-head parentheses appeared")
    assert(not printed.contains("Tutor"), message: "blank Tutor label appeared")
  } else if variant == "assignment-only-blank-id" {
    assert(not printed.contains("·"), message: "stray byline separator appeared")
    assert(not printed.contains("("), message: "stray running-head parentheses appeared")
  } else {
    let cols = query(<monash-three-line-table>).first().columns.len()
    assert(printed.contains("Author"), message: "Author header missing")
    assert(printed.contains("[Author 1]") and printed.contains("[Author 2]"))
    if variant == "no-ids" {
      assert.eq(cols, 2, message: "expected 2 columns without Student ID")
      assert(not printed.contains("Student ID"), message: "empty Student ID column appeared")
      assert(printed.contains("Contribution"), message: "Contribution header missing")
    } else if variant in ("names-only", "whitespace-all", "styled-blank") {
      assert.eq(cols, 1, message: "expected 1 column when optional fields are absent or blank")
      assert(not printed.contains("Student ID"), message: "empty Student ID column appeared")
      assert(not printed.contains("Contribution"), message: "empty Contribution column appeared")
    } else if variant == "mixed-ids" {
      assert.eq(cols, 2, message: "expected 2 columns with mixed Student IDs")
      assert(printed.contains("Student ID"), message: "Student ID header missing")
      assert(printed.contains("[Student ID]"), message: "present student ID missing")
      assert(not printed.contains("Contribution"), message: "empty Contribution column appeared")
    }
  }
}
