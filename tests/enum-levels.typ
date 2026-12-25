// Nested enumerations use (a), (i), and (1) across levels 1, 2, and 3, cycling on level 4.
#import "@preview/unofficial-monash-report:0.2.1": *
#let mode = sys.inputs.at("mode", default: "assignment")
#let mark(name) = [#box(width: 0pt)#label(name)]
#show: body => {
  show regex("^\(([a-z]+|[0-9]+)\)$"): it => {
    metadata((enum-label: it.text))
    it
  }
  if mode == "report" {
    report(title: [Enumeration Levels], unit: "UNIT0000 · Example Unit", body)
  } else {
    assignment(title: [Enumeration Levels], unit: "UNIT0000 Example Unit", body)
  }
}
#if mode == "report" [= Nested Enumerations] else [
  #question(marks: 6)[Check three-level enumeration numbering.]
]
+ #mark("l1a")Top-level part one.
  + #mark("l2a")Second-level sub-part one.
    + #mark("l3a")Third-level item one.
      + #mark("l4a")Fourth-level item cycles cleanly.
    + #mark("l3b")Third-level item two.
  + #mark("l2b")Second-level sub-part two.
+ #mark("l1b")Top-level part two.
#context {
  let labels = query(metadata)
    .filter(m => type(m.value) == dictionary and "enum-label" in m.value)
    .map(m => m.value.enum-label)
  assert.eq(labels, ("(a)", "(i)", "(1)", "(a)", "(2)", "(ii)", "(b)"))
  let at(name) = locate(label(name)).position()
  assert(at("l1a").x < at("l2a").x, message: "level 2 did not indent")
  assert(at("l2a").x < at("l3a").x, message: "level 3 did not indent")
  assert(at("l3a").x < at("l4a").x, message: "level 4 did not indent")
}
