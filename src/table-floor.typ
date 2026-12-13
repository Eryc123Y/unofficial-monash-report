#import "design.typ": zero, full
#import "ast.typ": has-unsafe, sequence-func, styled-func, safe-leaves, stateful-funcs
#import "ast.typ": symbol-func, inline-wrappers
#import "sanitize.typ": sanitize-head
#let sized-elements = (box, block, rect, square, circle, ellipse, image, line, polygon, curve)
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
#let grid-cells(children) = {
  let out = ()
  for child in children {
    if child.func() in (grid.header, grid.footer, table.header, table.footer) {
      out += grid-cells(child.children)
    } else if child.func() not in (grid.hline, grid.vline, table.hline, table.vline) {
      out.push(child)
    }
  }
  out
}
// Unbreakable minimum horizontal extent of explicit fixed-width boxes, grids,
// stacks, and opaque graphics, while leaving ordinary text wrappable (zero).
#let min-fixed-width(node) = if type(node) != content or node == [] {
  zero
} else if node.func() in safe-leaves or node.func() in stateful-funcs or (
  node.func() in text-leaves
) {
  zero
} else if node.func() == sequence-func {
  node.children.map(min-fixed-width).fold(zero, calc.max)
} else if node.func() == styled-func {
  min-fixed-width(node.child)
} else if node.func() == pad {
  let left = if node.has("left") { rel-inset(node.left) } else { zero }
  let right = if node.has("right") { rel-inset(node.right) } else { zero }
  let inner = min-fixed-width(node.body)
  if inner > zero { inner + left + right } else { zero }
} else if node.func() == stack {
  let dir = node.at("dir", default: ttb)
  let kids = node.children.map(min-fixed-width)
  if dir in (ltr, rtl) {
    let sp = if node.has("spacing") { rel-inset(node.spacing) } else { zero }
    kids.sum(default: zero) + sp * calc.max(kids.len() - 1, 0)
  } else { kids.fold(zero, calc.max) }
} else if node.func() in (grid, table) {
  let raw-cols = node.at("columns", default: (auto,))
  let cols = if type(raw-cols) == int {
    (auto,) * calc.max(raw-cols, 1)
  } else if type(raw-cols) == array {
    if raw-cols.len() == 0 { (auto,) } else { raw-cols }
  } else { (raw-cols,) }
  let ncols = cols.len()
  let col-min = cols.map(t => {
    let l = abs-length(t)
    if l != none { l } else { zero }
  })
  let gcount = calc.max(ncols - 1, 0)
  let g = node.at("column-gutter", default: ())
  let graw = if type(g) == array { g } else { (g,) * gcount }
  let gwidths = graw.slice(0, calc.min(graw.len(), gcount)).map(rel-inset)
  let gpad = if gwidths.len() > 0 { gwidths.last() } else { zero }
  let gutters = gwidths + (gpad,) * calc.max(gcount - gwidths.len(), 0)
  let base-inset = node-horiz-inset(node)
  let (row, col, occ) = (0, 0, ())
  for cell in grid-cells(node.at("children", default: ())) {
    while (row, col) in occ {
      col += 1
      if col >= ncols { col = 0; row += 1 }
    }
    let is-cell = cell.func() in (grid.cell, table.cell)
    let x = if is-cell and cell.has("x") and cell.x != auto { cell.x } else { col }
    let y = if is-cell and cell.has("y") and cell.y != auto { cell.y } else { row }
    let cspan = if is-cell { calc.min(cell.at("colspan", default: 1), ncols - x) } else { 1 }
    let rspan = if is-cell { cell.at("rowspan", default: 1) } else { 1 }
    for dy in range(rspan) {
      for dx in range(cspan) { if dy > 0 or dx > 0 { occ.push((y + dy, x + dx)) } }
    }
    let body = if is-cell { cell.body } else { cell }
    let inner = min-fixed-width(body)
    if inner > zero {
      let cx = if is-cell and cell.has("inset") and cell.inset != auto {
        dict-horiz-inset(cell.inset)
      } else { base-inset }
      let need = inner + cx
      if cspan == 1 {
        col-min.at(x) = calc.max(col-min.at(x), need)
      } else {
        let sg = gutters.slice(x, x + cspan - 1).sum(default: zero)
        let each = calc.max(zero, need - sg) / cspan
        for j in range(x, x + cspan) { col-min.at(j) = calc.max(col-min.at(j), each) }
      }
    }
    col = x + cspan
    if col >= ncols { col = 0; row += 1 }
  }
  col-min.sum(default: zero) + gutters.sum(default: zero)
} else if node.func() in sized-elements {
  let explicit = if node.has("width") { abs-length(node.width) } else { none }
  let line-len = if node.func() == line and node.has("length") {
    abs-length(node.length)
  } else { none }
  if explicit != none {
    explicit
  } else if line-len != none {
    line-len
  } else if node.has("width") and type(node.width) in (ratio, relative) {
    zero
  } else if node.func() in (square, circle, ellipse, image, polygon, curve) {
    measure(if has-unsafe(node) { sanitize-head(node) } else { node }).width
  } else if node.has("body") {
    let inner = min-fixed-width(node.body)
    if inner > zero {
      inner + node-horiz-inset(node)
    } else if node.func() == box {
      measure(sanitize-head(node)).width
    } else { zero }
  } else { zero }
} else if node.func() in (scale, rotate, skew) {
  measure(if has-unsafe(node) { sanitize-head(node) } else { node }).width
} else if node.func() in inline-wrappers or node.func() in (link, align, move) {
  min-fixed-width(node.body)
} else if node.has("body") {
  min-fixed-width(node.body)
} else {
  measure(if has-unsafe(node) { sanitize-head(node) } else { node }).width
}
