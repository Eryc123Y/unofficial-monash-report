// Report author tables omit empty Student ID and Contribution columns, and
// unordered bullet lists keep the aligned square marker across wrapped and
// nested items.
#import "@preview/unofficial-monash-report:0.2.0": *
#import "../src/design.typ": square-bullet-size, square-bullet-baseline, zero
#let variant = sys.inputs.at("variant", default: "no-ids")
#let mark(name) = [#box(width: zero)#label(name)]
#let groups = (
  no-ids: (
    (name: [\[Author 1\]], contribution: [Problem formulation and literature review]),
    (name: [\[Author 2\]], student-id: none, contribution: [Implementation and experiments]),
    (name: [\[Author 3\]], student-id: "", contribution: [Analysis and documentation]),
  ),
  names-only: (
    (name: [\[Author 1\]]),
    (name: [\[Author 2\]], student-id: none, contribution: []),
  ),
  mixed-ids: (
    (name: [\[Author 1\]], student-id: [\[Student ID\]]),
    (name: [\[Author 2\]], student-id: none),
    (name: [\[Author 3\]]),
  ),
)
#show: body => {
  show regex(".+"): it => { metadata((printed: it.text)); it }
  report(
    title: [Group Report Cover and Lists],
    subtitle: [Regression test for cover author columns and unordered bullet markers],
    unit: "UNIT0000 · Example Unit",
    doc-type: [Technical Report],
    authors: groups.at(variant),
    supervisor: [\[Supervisor Name\]],
    date: datetime(year: 2026, month: 11, day: 13),
    outline: false,
    body,
  )
}
= Bullet List Alignment
The items below check square marker alignment on single-line, wrapped, and nested lists:
- #mark("single")Single-line item with ascenders, descenders, and inline math $x^2 + y^2$.
- #mark("wrap-start")Multi-line wrapped item that contains enough prose to span at least two
  lines across the A4 text block, verifying that the square marker aligns with the first line
  while wrapped lines hang cleanly beneath the item text.#mark("wrap-end")
- #mark("level-1")First-level item introducing nested sub-items:
  - #mark("level-2")Second-level nested item with a short phrase.
    - #mark("level-3")Third-level nested item verifying consistent marker geometry and nesting.
  - Second-level sibling item wrapping onto another line to confirm that nested multi-line
    items also keep the square marker aligned on their first line.
#context {
  let printed = query(metadata).filter(it => type(it.value) == dictionary)
    .filter(it => it.value.keys() == ("printed",)).map(it => it.value.printed).join(" ")
    .replace(regex("\\s+"), " ")
  let cols = query(<monash-three-line-table>).first().columns.len()
  assert(printed.contains("Author"), message: "Author header missing")
  assert(printed.contains("[Author 1]") and printed.contains("[Author 2]"))
  if variant == "no-ids" {
    assert.eq(cols, 2, message: "expected 2 columns without Student ID")
    assert(not printed.contains("Student ID"), message: "empty Student ID column appeared")
    assert(printed.contains("Contribution"), message: "Contribution header missing")
  } else if variant == "names-only" {
    assert.eq(cols, 1, message: "expected 1 column with names only")
    assert(not printed.contains("Student ID"), message: "empty Student ID column appeared")
    assert(not printed.contains("Contribution"), message: "empty Contribution column appeared")
  } else if variant == "mixed-ids" {
    assert.eq(cols, 2, message: "expected 2 columns with mixed Student IDs")
    assert(printed.contains("Student ID"), message: "Student ID header missing")
    assert(printed.contains("[Student ID]"), message: "present student ID missing")
    assert(not printed.contains("Contribution"), message: "empty Contribution column appeared")
  }
  let expected-marker = box(
    width: square-bullet-size, height: square-bullet-size, fill: monash-black,
    baseline: square-bullet-baseline,
  )
  assert.eq(list.marker, expected-marker, message: "unexpected unordered list marker")
  let at(name) = locate(label(name)).position()
  assert(at("wrap-end").y > at("wrap-start").y, message: "multi-line item did not wrap")
  assert(at("level-1").x < at("level-2").x, message: "level 2 must indent past level 1")
  assert(at("level-2").x < at("level-3").x, message: "level 3 must indent past level 2")
}
