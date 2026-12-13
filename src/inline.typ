#import "design.typ": zero, monash-black
#let sequence-func = [].func()
#let symbol-func = [~].func()
#let styled-func = text(fill: monash-black)[].func()
#let context-func = (context []).func()
#let counter-update-func = counter("unofficial-monash-report-probe").step().func()
#let state-update-func = state("unofficial-monash-report-probe", 0).update(0).func()
#let stateful-funcs = (footnote, counter-update-func, state-update-func)
#let inline-wrappers = (
  emph, strong, underline, strike, overline, smallcaps, sub, super, highlight,
)
#let safe-leaves = ([ ].func(), linebreak, parbreak, h, smartquote)
#let has-unsafe(node) = {
  let value-unsafe(value) = if type(value) == content {
    has-unsafe(value)
  } else if type(value) == array {
    value.any(value-unsafe)
  } else { false }
  if type(node) != content or node == [] {
    false
  } else if node.has("label") or node.func() in stateful-funcs {
    true
  } else if node.func() == sequence-func {
    node.children.any(has-unsafe)
  } else if node.func() == styled-func {
    has-unsafe(node.child)
  } else if node.func() in safe-leaves or node.func() in (
    text, symbol-func, raw, ref, cite, context-func, metadata,
  ) {
    false
  } else {
    node.fields().values().any(value-unsafe)
  }
}
// Recursively strip footnotes, labels, and counter/state updates inside math ASTs.
#let sanitize-math(node) = if type(node) != content or node == [] {
  node
} else if node.func() in stateful-funcs {
  []
} else if node.func() == sequence-func {
  node.children.map(sanitize-math).join()
} else if node.func() == styled-func {
  if node.has("label") or has-unsafe(node.child) { sanitize-math(node.child) } else { node }
} else if not has-unsafe(node) {
  node
} else if node.func() == math.frac {
  math.frac(sanitize-math(node.num), sanitize-math(node.denom))
} else if node.func() == math.attach {
  let fields = node.fields()
  let base = sanitize-math(fields.remove("base"))
  let _ = fields.remove("label", default: none)
  let clean = (:)
  for (k, v) in fields { clean.insert(k, sanitize-math(v)) }
  math.attach(base, ..clean)
} else if node.func() == math.accent {
  math.accent(sanitize-math(node.base), node.accent)
} else if node.has("body") {
  sanitize-math(node.body)
} else {
  []
}
// Strip footnotes, labels, and counter/state updates before measuring or rendering
// headings in running heads and contents entries, while keeping @ref and #context.
#let sanitize-head(node) = if type(node) != content or node == [] {
  node
} else if node.func() in stateful-funcs {
  []
} else if node.func() == sequence-func {
  node.children.map(sanitize-head).join()
} else if node.func() == styled-func {
  if node.has("label") or has-unsafe(node.child) { sanitize-head(node.child) } else { node }
} else if node.func() in safe-leaves {
  if not node.has("label") {
    node
  } else if node.func() == h {
    h(node.amount)
  } else if node.func() == smartquote {
    smartquote(double: node.at("double", default: true))
  } else { node.func()() }
} else if node.func() == text {
  if node.has("text") { text(node.text) } else { [] }
} else if node.func() == symbol-func {
  if node.has("label") and node.has("text") { text(node.text) } else { node }
} else if node.func() == ref {
  if node.has("label") {
    let fields = node.fields()
    let target = fields.remove("target")
    let _ = fields.remove("label", default: none)
    ref(target, ..fields)
  } else { node }
} else if node.func() == cite {
  if node.has("label") {
    let fields = node.fields()
    let key = fields.remove("key")
    let _ = fields.remove("label", default: none)
    cite(key, ..fields)
  } else { node }
} else if node.func() == context-func {
  node
} else if node.func() in inline-wrappers {
  let fn = node.func()
  let fields = node.fields()
  let inner = fields.remove("body")
  let _ = fields.remove("label", default: none)
  fn(..fields, sanitize-head(inner))
} else if node.func() == link {
  link(node.dest, sanitize-head(node.body))
} else if node.func() == raw {
  let fields = node.fields()
  let source = fields.remove("text")
  let _ = fields.remove("label", default: none)
  raw(..fields, source)
} else if node.func() == math.equation {
  if not has-unsafe(node) {
    node
  } else {
    let fields = node.fields()
    let inner = fields.remove("body")
    let _ = fields.remove("label", default: none)
    math.equation(..fields, sanitize-math(inner))
  }
} else if node.func() == box {
  let inner = node.at("body", default: none)
  if not has-unsafe(node) {
    node
  } else {
    let fields = node.fields()
    let _ = fields.remove("body", default: none)
    let _ = fields.remove("label", default: none)
    box(..fields, sanitize-head(inner))
  }
} else if node.func() == metadata {
  if node.has("label") { [] } else { node }
} else if node.has("body") {
  sanitize-head(node.body)
} else {
  []
}
// Flatten inline content into spaces, styled text pieces, and atomic inline items.
#let inline-tokens(node, wrap: x => x) = if node == none or node == [] {
  ()
} else if type(node) == str {
  let parts = node.split(regex("\\s+"))
  let out = ()
  for (i, part) in parts.enumerate() {
    if i > 0 { out.push((space: true)) }
    if part != "" { out.push((space: false, content: wrap(part), text: part, wrap: wrap)) }
  }
  out
} else if node.func() in stateful-funcs {
  ()
} else if node.func() in ([ ].func(), linebreak, parbreak) {
  ((space: true),)
} else if node.func() == text and node.has("text") {
  inline-tokens(node.text, wrap: wrap)
} else if node.func() in inline-wrappers {
  let fn = node.func()
  let fields = node.fields()
  let inner = fields.remove("body")
  let _ = fields.remove("label", default: none)
  inline-tokens(inner, wrap: x => wrap(fn(..fields, x)))
} else if node.func() == link {
  let dest = node.dest
  inline-tokens(node.body, wrap: x => wrap(link(dest, x)))
} else if node.func() == raw and not node.at("block", default: false) {
  let fields = node.fields()
  let source = fields.remove("text")
  let _ = fields.remove("label", default: none)
  inline-tokens(source, wrap: x => wrap(raw(..fields, x)))
} else if node.func() == sequence-func {
  node.children.map(child => inline-tokens(child, wrap: wrap)).flatten()
} else {
  ((space: false, content: wrap(node), text: none, wrap: wrap),)
}
// Group non-space tokens into whitespace-separated words, preserving formatting.
#let word-groups(node) = {
  let groups = ()
  let current = ()
  for token in inline-tokens(node) {
    if token.space {
      if current.len() > 0 { groups.push(current); current = () }
    } else {
      current.push(token)
    }
  }
  if current.len() > 0 { groups.push(current) }
  groups
}
#let render-group(group) = group.map(token => token.content).join()
#let render-groups(groups) = groups.map(render-group).join([ ])
// Count wrapped lines accurately, accounting for paragraph leading between lines.
#let wrapped-lines(body, budget) = {
  let one = measure([A]).height
  let step = measure([A\ A]).height - one
  let h = measure(width: budget, body).height
  if step <= zero { 1 } else { 1 + calc.round((h - one) / step) }
}
// Break only indivisible runs wider than `budget`, keeping native CJK breaks intact.
#let fix-segment(seg, budget) = {
  let sw = measure(seg).width
  if budget <= zero or sw <= budget { return seg }
  let lines = wrapped-lines(seg, budget)
  if lines <= 1 { return seg.clusters().join("\u{200b}") }
  if lines >= calc.ceil(sw / budget) { return seg }
  let cs = seg.clusters()
  if cs.len() <= 2 { return cs.join("\u{200b}") }
  let mid = calc.quo(cs.len(), 2)
  fix-segment(cs.slice(0, mid).join(), budget) + fix-segment(cs.slice(mid).join(), budget)
}
// Insert soft zero-width break opportunities only where Typst cannot wrap a run
// within `budget`, checking each hyphen/slash segment before verifying the whole token.
#let break-long-token(tok, budget) = {
  let w = measure(tok).width
  if budget <= zero or w <= budget { return tok }
  let segs = tok.text.matches(regex("[^-/]+[-/]?|[-/]")).map(m => m.text)
  let out = segs.map(seg => fix-segment(seg, budget)).join(default: "")
  if wrapped-lines(out, budget) < calc.ceil(w / budget) {
    tok.text.clusters().join("\u{200b}")
  } else { out }
}
// Minimum character length of a single non-space token that could exceed `budget`.
#let min-overflow-chars(budget) = {
  let wide = calc.max(measure("W").width, text.size) * 1.3
  if wide <= zero or budget <= zero { 2 } else { calc.max(2, calc.floor(budget / wide)) }
}
// True if `node` may contain a non-whitespace token wider than `budget`.
#let has-long-token(node, budget) = if budget <= zero or node == none or node == [] {
  false
} else if type(node) == str {
  node.matches(regex("[^ \t\r\n]+")).any(m => measure(m.text).width > budget)
} else if node.func() == text and node.has("text") {
  has-long-token(node.text, budget)
} else if node.func() == raw {
  node.text.matches(regex("[^ \t\r\n]+")).any(m => measure(raw(m.text)).width > budget)
} else if node.func() == sequence-func {
  node.children.any(child => has-long-token(child, budget))
} else if node.func() == styled-func {
  if has-unsafe(node.child) {
    // Cannot safely measure `node` without replaying nested effects; check conservatively.
    true
  } else {
    let styled-w = measure(node).width
    if styled-w <= zero { false } else {
      let base = measure(node.child).width
      let factor = if base > zero { styled-w / base } else { 1.0 }
      if factor <= 0 { false } else { has-long-token(node.child, budget / factor) }
    }
  }
} else if node.func() in inline-wrappers or node.func() == link {
  has-long-token(node.body, budget)
} else {
  false
}
