#import "design.typ": zero, full
#import "ast.typ": sequence-func, styled-func, safe-leaves, stateful-funcs
#import "ast.typ": symbol-func, inline-wrappers
#let text-leaves = (text, symbol-func, raw, ref, cite, math.equation, metadata)
#let abs-length(v) = if type(v) == length {
  v.to-absolute()
} else if type(v) == relative and v.ratio == 0 * full {
  v.length.to-absolute()
} else { none }
#let rel-inset(v) = if v == none { zero } else {
  let l = abs-length(v)
  if l != none { l } else { zero }
}
#let dict-horiz-inset(inset) = if type(inset) == dictionary {
  let fb = inset.at("x", default: inset.at("rest", default: zero))
  rel-inset(inset.at("left", default: fb)) + rel-inset(inset.at("right", default: fb))
} else { 2 * rel-inset(inset) }
#let node-horiz-inset(node) = if not node.has("inset") { zero } else {
  dict-horiz-inset(node.inset)
}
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
#let measure-container(node, drop-text: false) = {
  measure({
    show [ ].func(): linebreak()
    show text: if drop-text { none } else { widest-word }
    show footnote: none
    node
  }).width
}
#let fixed-shapes = (box, block, rect, square, circle, ellipse)
#let is-text-dependent(node) = if type(node) != content or node == [] {
  false
} else if node.func() in safe-leaves or node.func() in stateful-funcs or (
  node.func() in text-leaves
) {
  false
} else if node.func() == sequence-func {
  node.children.any(is-text-dependent)
} else if node.func() == styled-func {
  is-text-dependent(node.child)
} else if node.func() in fixed-shapes {
  if node.has("width") and abs-length(node.width) != none {
    false
  } else if node.has("body") {
    node.func() in (box, square, circle, ellipse) or is-text-dependent(node.body)
  } else { false }
} else if node.func() in (pad, link, align, move) or node.func() in inline-wrappers {
  is-text-dependent(node.body)
} else if node.func() in (image, line, polygon, curve) {
  false
} else {
  true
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
// stacks, and opaque graphics, while leaving plain wrappable text at zero.
#let min-fixed-width(node) = if type(node) != content or node == [] {
  zero
} else if node.func() in safe-leaves or node.func() in stateful-funcs or (
  node.func() in text-leaves
) {
  zero
} else if node.func() == sequence-func {
  node.children.map(min-fixed-width).fold(zero, calc.max)
} else if node.func() == styled-func {
  if has-container(node.child) {
    measure-container(node, drop-text: not is-text-dependent(node.child))
  } else { zero }
} else if node.func() == pad {
  let left = if node.has("left") { rel-inset(node.left) } else { zero }
  let right = if node.has("right") { rel-inset(node.right) } else { zero }
  let inner = min-fixed-width(node.body)
  if inner > zero { inner + left + right } else { zero }
} else if node.func() in (block, rect) {
  let explicit = if node.has("width") { abs-length(node.width) } else { none }
  if explicit != none {
    explicit
  } else if node.has("width") and type(node.width) in (ratio, relative) {
    zero
  } else if node.has("body") {
    let inner = min-fixed-width(node.body)
    if inner > zero { inner + node-horiz-inset(node) } else { zero }
  } else { zero }
} else if node.func() == box {
  let explicit = if node.has("width") { abs-length(node.width) } else { none }
  if explicit != none {
    if explicit <= zero { zero } else { explicit }
  } else if node.has("width") and type(node.width) in (ratio, relative) {
    zero
  } else { measure-container(node) }
} else if node.func() in inline-wrappers or node.func() in (link, align, move) {
  min-fixed-width(node.body)
} else {
  measure-container(node)
}
