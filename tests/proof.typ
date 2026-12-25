// Proof bodies: plain strings, list/enum closing items, and closing display equations
// whose equation numbers stay flush right with a real 6pt gap to the QED square.
#import "@preview/unofficial-monash-report:0.2.1": *
#import "../src/design.typ": qed-gap
#let mode = sys.inputs.at("mode", default: "assignment")
#show: body => {
  show "□": it => {
    metadata((kind: "qed"))
    it
  }
  show regex("^\((1\.1|1\.2|1\.3|1\.4|1|2|3|4)\)$"): it => {
    metadata((kind: "eqnum", text: it.text))
    it
  }
  if mode == "report" { report(title: [Proofs], body) } else { assignment(title: [Proofs], body) }
}
#if mode == "report" [= Proof Layouts]
#theorem[A string proof follows.]
#proof("This proof is a plain string.")
#theorem[A list proof follows.]
#proof[
  We check:
  - first case;
  - second case.
]
#theorem[A standalone equation precedes a proof ending with a numbered equation.]
$ x + y = z $ <eq-standalone>
#proof[
  We check:
  $ a &= b \ &= c $ <eq-proof-end>
]
Reference check: #box[#metadata((kind: "ref-start"))@eq-proof-end#metadata((kind: "ref-end"))].
#theorem[An unnumbered closing equation places the square flush right.]
#proof[
  Evaluating directly gives
  #math.equation(block: true, numbering: none)[$ u + v = w $]
]
#theorem[A wide closing numbered equation drops the square below without colliding.]
#proof[
  Expanding every term yields
  $ a_1 + a_2 + a_3 + a_4 + a_5 + a_6 + a_7 + a_8 + a_9 + a_10 + a_11 + a_12
    = b_1 + b_2 + b_3 + b_4 $
]
#theorem[Explicit per-equation right numbering overrides global left numbering.]
#[
  #set math.equation(number-align: left)
  #proof[
    Local alignment override gives
    #math.equation(block: true, number-align: right)[$ p + q = r $]
  ]
]
#let list-body = [
  We check:
  - first case;
  - second case.
]
#let enum-body = [
  We check:
  + first case;
  + second case, which is long enough to need a second line of text in the proof here.
]
#context {
  for body in (list-body, enum-body, [Inline text.]) {
    let width = 300pt
    let with-square = measure(block(width: width, proof(body))).height
    let plain-body = measure(block(width: width, block(breakable: true)[_Proof._ #body])).height
    assert(
      calc.abs((with-square - plain-body).pt()) < .01,
      message: "the square took a line of its own: " + repr((with-square, plain-body)),
    )
  }
  let nums = query(metadata)
    .filter(m => type(m.value) == dictionary and m.value.at("kind", default: none) == "eqnum")
    .map(m => (text: m.value.text, pos: m.location().position()))
  let qeds = query(metadata)
    .filter(m => type(m.value) == dictionary and m.value.at("kind", default: none) == "qed")
    .map(m => m.location().position())
  assert(nums.len() >= 4, message: "expected four numbered equations: " + repr(nums))
  let qed-width = measure([□]).width
  let standalone = nums.at(0)
  let proof-eq = nums.at(1)
  let wide-eq = nums.at(2)
  let override-eq = nums.at(3)
  assert(
    calc.abs((proof-eq.pos.x - standalone.pos.x).pt()) < 0.2,
    message: "closing equation number shifted left: " + repr((standalone, proof-eq)),
  )
  assert(
    calc.abs((wide-eq.pos.x - standalone.pos.x).pt()) < 0.2,
    message: "wide closing equation number shifted left: " + repr((standalone, wide-eq)),
  )
  assert(
    calc.abs((override-eq.pos.x - standalone.pos.x).pt()) < 0.2,
    message: "override equation number shifted left: " + repr((standalone, override-eq)),
  )
  // Real gap between QED square right edge and equation number left edge matches qed-gap (6pt).
  let proof-qed = qeds.at(2)
  let real-gap = proof-eq.pos.x - (proof-qed.x + qed-width)
  assert.eq(proof-qed.page, proof-eq.pos.page)
  assert(
    calc.abs((real-gap - qed-gap).pt()) < 0.6,
    message: "QED-to-number gap mismatch: " + repr((real-gap, qed-gap, proof-qed, proof-eq)),
  )
  // Explicit number-align: right under global left numbering keeps the same 6pt gap.
  let override-qed = qeds.at(5)
  let override-gap = override-eq.pos.x - (override-qed.x + qed-width)
  assert.eq(override-qed.page, override-eq.pos.page)
  assert(
    calc.abs((override-gap - qed-gap).pt()) < 0.6,
    message: "override QED gap mismatch: " + repr((override-gap, qed-gap)),
  )
  // Wide closing equation drops QED square below the equation number line.
  let wide-qed = qeds.at(4)
  assert(
    wide-qed.page > wide-eq.pos.page or wide-qed.y > wide-eq.pos.y + 4pt,
    message: "wide equation QED square did not drop below: " + repr((wide-qed, wide-eq)),
  )
  // Reference to closing equation does not contain a QED square.
  let ref-start = query(metadata)
    .find(m => type(m.value) == dictionary and m.value.at("kind", default: none) == "ref-start")
    .location().position()
  let ref-end = query(metadata)
    .find(m => type(m.value) == dictionary and m.value.at("kind", default: none) == "ref-end")
    .location().position()
  for q in qeds {
    assert(
      not (q.page == ref-start.page and q.x >= ref-start.x and q.x <= ref-end.x and
        calc.abs((q.y - ref-start.y).pt()) < 5),
      message: "QED square leaked into equation reference",
    )
  }
}
#proof(enum-body)
