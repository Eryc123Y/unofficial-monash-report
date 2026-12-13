#import "ast.typ": *
#import "math-sanitize.typ": take-slot, map-seq, sanitize-leaf, sanitize-math
#let trim-pieces(items) = {
  let (a, b) = (0, items.len())
  while a < b and items.at(a) == [ ] { a += 1 }
  while b > a and items.at(b - 1) == [ ] { b -= 1 }
  items.slice(a, b).join()
}
#let read-ctx(key) = {
  let slots = ()
  let (cd, skip) = (0, 0)
  for m in query(metadata) {
    if type(m.value) == dictionary {
      if m.value.at("monash-ctx-d", default: none) == key {
        if cd == 0 and m.value.delta > 0 { slots.push(()) }
        cd += m.value.delta
      } else if m.value.at("monash-ctx-skip", default: none) == key {
        skip += m.value.delta
      } else if (
        m.value.at("monash-ctx", default: none) == key
        and cd > 0 and skip == 0 and slots.len() > 0
      ) {
        slots.at(-1).push(m.value.piece)
      }
    }
  }
  slots.map(trim-pieces)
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
} else if sanitize-leaf(node) != none {
  (sanitize-leaf(node), idx)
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
} else if node.has("body") {
  sanitize-node(node.body, slots, idx)
} else {
  ([], idx)
}
// Strip footnotes, labels, context closures, and state updates before measuring
// or rendering headings and metadata in running heads and contents entries.
#let sanitize-head(node, hloc: none) = {
  let slots = if hloc != none and has-context(node) { read-ctx(hloc) } else { () }
  sanitize-node(node, slots, 0).first()
}
#let mark-one(key, c) = {
  metadata((monash-ctx-d: key, delta: 1))
  c
  metadata((monash-ctx-d: key, delta: -1))
}
#let mark-contexts(key, node) = if not has-context(node) {
  node
} else if node.func() == context-func {
  mark-one(key, node)
} else if node.func() == sequence-func {
  node.children.map(c => mark-contexts(key, c)).join()
} else if node.func() in inline-wrappers and not node.has("label") {
  let fn = node.func()
  let fields = node.fields()
  let inner = fields.remove("body")
  fn(..fields, mark-contexts(key, inner))
} else if node.func() == link and not node.has("label") {
  link(node.dest, mark-contexts(key, node.body))
} else if node.func() in (ref, cite) and not node.has("label") {
  let fields = node.fields()
  let primary = fields.remove(if node.func() == ref { "target" } else { "key" })
  if "supplement" in fields and type(fields.supplement) == content {
    fields.supplement = mark-contexts(key, fields.supplement)
  }
  (node.func())(primary, ..fields)
} else {
  show context-func: c => if c.has("label") and c.label == <monash-internal-ctx> {
    c
  } else { mark-one(key, c) }
  node
}
// Capture evaluated visible content (text, maths, quotes) of context blocks once at
// their real site, skipping footnotes and internal ref contexts while keeping labels.
#let capture-contexts(key, node) = {
  show footnote: fn => {
    metadata((monash-ctx-skip: key, delta: 1))
    fn
    metadata((monash-ctx-skip: key, delta: -1))
  }
  show math.equation: eq => {
    let fields = eq.fields()
    let inner = fields.remove("body")
    let _ = fields.remove("label", default: none)
    let clean = math.equation(..fields, sanitize-math(inner, (), 0).first())
    metadata((monash-ctx: key, piece: clean))
    metadata((monash-ctx-skip: key, delta: 1))
    eq
    metadata((monash-ctx-skip: key, delta: -1))
  }
  show smartquote: q => {
    metadata((monash-ctx: key, piece: smartquote(double: q.at("double", default: true))))
    q
  }
  show symbol-func: sym => {
    metadata((monash-ctx: key, piece: if sym.has("text") { text(sym.text) } else { sym }))
    sym
  }
  show text: t => {
    metadata((monash-ctx: key, piece: text(t.text)))
    t
  }
  show space-func: s => {
    metadata((monash-ctx: key, piece: [ ]))
    s
  }
  mark-contexts(key, node)
}
