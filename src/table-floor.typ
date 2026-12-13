#import "design.typ": zero, full
#import "ast.typ": sequence-func, space-func, styled-func, safe-leaves, stateful-funcs
#import "ast.typ": symbol-func, inline-wrappers
#let text-leaves = (text, symbol-func, raw, ref, cite, math.equation, metadata)
#let abs-length(v) = if type(v) == length {
  v.to-absolute()
} else if type(v) == relative and v.ratio == 0 * full {
  v.length.to-absolute()
} else { none }
// Shrink multi-word text runs inside measured containers to their widest single word
// so Typst's own layout engine computes exact minimum container widths (grids, stacks,
// inset boxes, graphics) without letting prose inflate the unbreakable floor.
#let widest-word(it) = if it.has("label") and it.label == <monash-minw-probe> {
  it
} else {
  let parts = it.text.matches(regex("[^ \t\r\n]+")).map(m => m.text)
  if parts.len() <= 1 { it } else {
    context {
      let best = ""
      let best-w = zero
      for p in parts {
        let w = measure([#text(p)<monash-minw-probe>]).width
        if w > best-w { best = p; best-w = w }
      }
      [#text(best)<monash-minw-probe>]
    }
  }
}
#let measure-container(node) = {
  measure({
    show space-func: linebreak()
    show text: widest-word
    show footnote: none
    node
  }).width
}
#let block-funcs = (
  block, rect, grid, table, stack, align, pad,
  figure, heading, list, enum, terms, quote, par,
)
#let is-block-level(node) = if type(node) != content or node == [] {
  false
} else if node.func() in block-funcs {
  true
} else if node.func() == styled-func {
  is-block-level(node.child)
} else { false }
// Split a sequence into unbroken inline runs; block containers always form their own runs.
#let unbroken-runs(children) = {
  let runs = ()
  let cur = ()
  for c in children {
    if type(c) == content and c.func() in (space-func, linebreak, parbreak) {
      if cur.len() > 0 { runs.push(cur); cur = () }
    } else if is-block-level(c) {
      if cur.len() > 0 { runs.push(cur); cur = () }
      runs.push((c,))
    } else {
      cur.push(c)
    }
  }
  if cur.len() > 0 { runs.push(cur) }
  runs
}
// True if `node` contains a non-zero structural container (ignoring 0pt label probes).
#let has-container(node) = if type(node) != content or node == [] {
  false
} else if node.func() in safe-leaves or node.func() in stateful-funcs or (
  node.func() in text-leaves
) {
  false
} else if node.func() == sequence-func {
  node.children.any(has-container)
} else if node.func() == styled-func {
  has-container(node.child)
} else if node.func() in (pad, block, rect) {
  let explicit = if node.has("width") { abs-length(node.width) } else { none }
  if explicit != none {
    explicit > zero
  } else if node.has("body") { has-container(node.body) } else { false }
} else if node.func() == box {
  let explicit = if node.has("width") { abs-length(node.width) } else { none }
  if explicit != none and explicit <= zero { false } else { true }
} else if node.func() in inline-wrappers or node.func() in (link, align, move) {
  has-container(node.body)
} else {
  true
}
// Unbreakable minimum horizontal extent of structural containers, boxes, grids,
// stacks, and opaque graphics, preserving outer style layers while leaving plain
// wrappable text at zero.
#let min-fixed-in(node, wrap) = if type(node) != content or node == [] or not has-container(node) {
  zero
} else if node.func() == sequence-func {
  unbroken-runs(node.children).map(run => {
    let items = run.filter(has-container)
    if items.len() == 0 {
      zero
    } else if items.len() == 1 {
      min-fixed-in(items.first(), wrap)
    } else {
      measure-container(wrap(items.join()))
    }
  }).fold(zero, calc.max)
} else if node.func() == styled-func {
  let st = node.func()
  let styles = node.styles
  min-fixed-in(node.child, c => wrap(st(c, styles)))
} else if node.func() in inline-wrappers {
  let fn = node.func()
  let fields = node.fields()
  let inner = fields.remove("body")
  let _ = fields.remove("label", default: none)
  min-fixed-in(inner, c => wrap(fn(..fields, c)))
} else if node.func() in (link, align, move) {
  min-fixed-in(node.body, wrap)
} else if node.func() == pad {
  let inner = min-fixed-in(node.body, wrap)
  if inner > zero {
    let fields = node.fields()
    let _ = fields.remove("body", default: none)
    let _ = fields.remove("label", default: none)
    measure(wrap(pad(..fields, box(width: inner)))).width
  } else { zero }
} else if node.func() in (block, rect, box) and node.has("width") and (
  type(node.width) in (ratio, relative) and abs-length(node.width) == none
) {
  zero
} else if node.func() in (block, rect) and node.at("width", default: auto) == auto and (
  node.has("body")
) {
  let inner = min-fixed-in(node.body, wrap)
  if inner > zero {
    let fields = node.fields()
    let _ = fields.remove("body", default: none)
    let _ = fields.remove("label", default: none)
    let _ = fields.remove("width", default: none)
    let _ = fields.remove("height", default: none)
    measure(wrap((node.func())(..fields, width: auto, box(width: inner)))).width
  } else { zero }
} else {
  measure-container(wrap(node))
}
#let min-fixed-width(node) = min-fixed-in(node, x => x)
