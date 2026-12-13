#import "design.typ": monash-black
#let sequence-func = [].func()
#let space-func = [ ].func()
#let symbol-func = [~].func()
#let styled-func = text(fill: monash-black)[].func()
#let context-func = (context []).func()
#let counter-update-func = counter("unofficial-monash-report-probe").step().func()
#let state-update-func = state("unofficial-monash-report-probe", 0).update(0).func()
#let stateful-funcs = (footnote, counter-update-func, state-update-func)
#let inline-wrappers = (
  emph, strong, underline, strike, overline, smallcaps, sub, super, highlight,
)
#let safe-leaves = (space-func, linebreak, parbreak, h, smartquote)
#let math-body-funcs = (
  math.lr, math.underline, math.overline, math.cancel,
  math.limits, math.scripts, math.mid, math.stretch,
)
#let math-annot-funcs = (
  math.underbrace, math.overbrace, math.underbracket, math.overbracket,
  math.underparen, math.overparen, math.undershell, math.overshell,
)
#let walk-any(node, pred) = {
  let val(v) = if type(v) == content {
    walk-any(v, pred)
  } else if type(v) == array { v.any(val) } else { false }
  if type(node) != content or node == [] {
    false
  } else if pred(node) {
    true
  } else if node.func() == sequence-func {
    node.children.any(c => walk-any(c, pred))
  } else if node.func() == styled-func {
    walk-any(node.child, pred)
  } else if node.func() in safe-leaves or node.func() in (text, symbol-func, raw, metadata) {
    false
  } else { node.fields().values().any(val) }
}
#let has-context(node) = walk-any(node, n => n.func() == context-func)
#let has-unsafe(node) = walk-any(
  node,
  n => n.has("label") or n.func() in stateful-funcs or n.func() == context-func,
)
#let wrap-one-ctx(loc, c) = {
  show footnote: fn => {
    metadata((monash-ctx-fn: loc, delta: 1))
    fn
    metadata((monash-ctx-fn: loc, delta: -1))
  }
  show text: t => {
    metadata((monash-ctx: loc, text: t.text))
    t
  }
  show space-func: s => {
    metadata((monash-ctx: loc, text: " "))
    s
  }
  metadata((monash-ctx-d: loc, delta: 1))
  c
  metadata((monash-ctx-d: loc, delta: -1))
}
// Capture evaluated visible text of context blocks inside a heading at its real
// location, excluding footnote markers while preserving all labels and effects.
#let capture-contexts(loc, node) = if not has-context(node) {
  node
} else if node.func() == context-func {
  wrap-one-ctx(loc, node)
} else if node.func() == sequence-func {
  node.children.map(c => capture-contexts(loc, c)).join()
} else if node.func() in inline-wrappers and not node.has("label") {
  let fn = node.func()
  let fields = node.fields()
  let inner = fields.remove("body")
  fn(..fields, capture-contexts(loc, inner))
} else if node.func() == link and not node.has("label") {
  link(node.dest, capture-contexts(loc, node.body))
} else {
  show context-func: c => wrap-one-ctx(loc, c)
  node
}
#let read-ctx(loc) = {
  let slots = ()
  let (cd, fd) = (0, 0)
  for m in query(metadata) {
    if type(m.value) == dictionary {
      if m.value.at("monash-ctx-d", default: none) == loc {
        if cd == 0 and m.value.delta > 0 { slots.push("") }
        cd += m.value.delta
      } else if m.value.at("monash-ctx-fn", default: none) == loc {
        fd += m.value.delta
      } else if (
        m.value.at("monash-ctx", default: none) == loc
        and cd > 0 and fd == 0 and slots.len() > 0
      ) {
        slots.at(-1) += m.value.text
      }
    }
  }
  slots.map(s => s.trim())
}
#let take-slot(slots, idx) = {
  let text-val = slots.at(idx, default: "")
  (if text-val != "" { text-val } else { [] }, idx + 1)
}
#let map-seq(items, fn, slots, idx) = {
  let out = ()
  for item in items {
    let (clean, next) = fn(item, slots, idx)
    out.push(clean)
    idx = next
  }
  (out, idx)
}
// Recursively strip footnotes, labels, context closures, and counter/state updates
// inside math ASTs while preserving mathematical structure.
#let sanitize-math(node, slots, idx) = if type(node) != content or node == [] {
  (node, idx)
} else if node.func() in stateful-funcs {
  ([], idx)
} else if node.func() == context-func {
  take-slot(slots, idx)
} else if node.func() == sequence-func {
  let (items, next) = map-seq(node.children, sanitize-math, slots, idx)
  (items.join(), next)
} else if node.func() == styled-func {
  if node.has("label") or has-unsafe(node.child) {
    sanitize-math(node.child, slots, idx)
  } else { (node, idx) }
} else if not has-unsafe(node) {
  (node, idx)
} else if node.func() == math.root {
  let index = node.at("index", default: none)
  let (c-idx, i1) = if index != none { sanitize-math(index, slots, idx) } else { (none, idx) }
  let (c-rad, i2) = sanitize-math(node.radicand, slots, i1)
  (math.root(c-idx, c-rad), i2)
} else if node.func() == math.frac {
  let (c-num, i1) = sanitize-math(node.num, slots, idx)
  let (c-den, i2) = sanitize-math(node.denom, slots, i1)
  (math.frac(c-num, c-den), i2)
} else if node.func() == math.binom {
  let (c-up, i1) = sanitize-math(node.upper, slots, idx)
  let (c-lo, i2) = sanitize-math(node.lower, slots, i1)
  (math.binom(c-up, c-lo), i2)
} else if node.func() == math.attach {
  let fields = node.fields()
  let (base, cur) = sanitize-math(fields.remove("base"), slots, idx)
  let _ = fields.remove("label", default: none)
  let clean = (:)
  for (k, v) in fields {
    let (cv, next) = sanitize-math(v, slots, cur)
    clean.insert(k, cv)
    cur = next
  }
  (math.attach(base, ..clean), cur)
} else if node.func() == math.accent {
  let fields = node.fields()
  let (base, next) = sanitize-math(fields.remove("base"), slots, idx)
  let acc = fields.remove("accent")
  let _ = fields.remove("label", default: none)
  (math.accent(base, acc, ..fields), next)
} else if node.func() in math-body-funcs {
  let fn = node.func()
  let fields = node.fields()
  let (inner, next) = sanitize-math(fields.remove("body"), slots, idx)
  let _ = fields.remove("label", default: none)
  (fn(..fields, inner), next)
} else if node.func() in math-annot-funcs {
  let fn = node.func()
  let (body, i1) = sanitize-math(node.body, slots, idx)
  let annot = node.at("annotation", default: none)
  let (c-ann, i2) = if annot != none { sanitize-math(annot, slots, i1) } else { (none, i1) }
  (fn(body, c-ann), i2)
} else if node.func() in (math.vec, math.cases) {
  let fn = node.func()
  let fields = node.fields()
  let (items, next) = map-seq(fields.remove("children"), sanitize-math, slots, idx)
  let _ = fields.remove("label", default: none)
  (fn(..fields, ..items), next)
} else if node.func() == math.mat {
  let fields = node.fields()
  let rows = fields.remove("rows")
  let _ = fields.remove("label", default: none)
  let (clean-rows, cur) = ((), idx)
  for row in rows {
    let (items, next) = map-seq(row, sanitize-math, slots, cur)
    clean-rows.push(items)
    cur = next
  }
  (math.mat(..fields, ..clean-rows), cur)
} else if node.func() == math.class {
  let (inner, next) = sanitize-math(node.body, slots, idx)
  (math.class(node.class, inner), next)
} else if node.func() == math.op {
  let fields = node.fields()
  let (inner, next) = sanitize-math(fields.remove("text"), slots, idx)
  let _ = fields.remove("label", default: none)
  (math.op(..fields, inner), next)
} else if node.has("body") {
  sanitize-math(node.body, slots, idx)
} else {
  ([], idx)
}
#let sanitize-node(node, slots, idx) = if type(node) != content or node == [] {
  (node, idx)
} else if node.func() in stateful-funcs {
  ([], idx)
} else if node.func() == context-func {
  take-slot(slots, idx)
} else if node.func() == sequence-func {
  let (items, next) = map-seq(node.children, sanitize-node, slots, idx)
  (items.join(), next)
} else if node.func() == styled-func {
  if node.has("label") or has-unsafe(node.child) {
    sanitize-node(node.child, slots, idx)
  } else { (node, idx) }
} else if node.func() in safe-leaves {
  let out = if not node.has("label") {
    node
  } else if node.func() == h {
    h(node.amount)
  } else if node.func() == smartquote {
    smartquote(double: node.at("double", default: true))
  } else { node.func()() }
  (out, idx)
} else if node.func() == text {
  (if node.has("text") { text(node.text) } else { [] }, idx)
} else if node.func() == symbol-func {
  (if node.has("label") and node.has("text") { text(node.text) } else { node }, idx)
} else if node.func() in (ref, cite) {
  if not node.has("label") and not has-unsafe(node) {
    (node, idx)
  } else {
    let fields = node.fields()
    let primary = fields.remove(if node.func() == ref { "target" } else { "key" })
    let _ = fields.remove("label", default: none)
    let cur = idx
    if "supplement" in fields and type(fields.supplement) == content {
      let (clean, next) = sanitize-node(fields.supplement, slots, cur)
      fields.supplement = clean
      cur = next
    }
    ((node.func())(primary, ..fields), cur)
  }
} else if node.func() in inline-wrappers {
  let fn = node.func()
  let fields = node.fields()
  let inner = fields.remove("body")
  let _ = fields.remove("label", default: none)
  let (clean, next) = sanitize-node(inner, slots, idx)
  (fn(..fields, clean), next)
} else if node.func() == link {
  let (clean, next) = sanitize-node(node.body, slots, idx)
  (link(node.dest, clean), next)
} else if node.func() == raw {
  let fields = node.fields()
  let source = fields.remove("text")
  let _ = fields.remove("label", default: none)
  (raw(..fields, source), idx)
} else if node.func() == math.equation {
  if not has-unsafe(node) {
    (node, idx)
  } else {
    let fields = node.fields()
    let inner = fields.remove("body")
    let _ = fields.remove("label", default: none)
    let (clean, next) = sanitize-math(inner, slots, idx)
    (math.equation(..fields, clean), next)
  }
} else if node.func() == box {
  let inner = node.at("body", default: none)
  if not has-unsafe(node) {
    (node, idx)
  } else {
    let fields = node.fields()
    let _ = fields.remove("body", default: none)
    let _ = fields.remove("label", default: none)
    let (clean, next) = sanitize-node(inner, slots, idx)
    (box(..fields, clean), next)
  }
} else if node.func() == metadata {
  (if node.has("label") { [] } else { node }, idx)
} else if node.has("body") {
  sanitize-node(node.body, slots, idx)
} else {
  ([], idx)
}
// Strip footnotes, labels, context closures, and state updates before measuring
// or rendering headings in running heads and contents entries.
#let sanitize-head(node, hloc: none) = {
  let slots = if hloc != none and has-context(node) { read-ctx(hloc) } else { () }
  sanitize-node(node, slots, 0).first()
}
