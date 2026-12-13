#import "design.typ": *
#import "question.typ": show-question
#import "theorems.typ": show-statement, chapter-prefixed
#import "inline.typ": min-inline-width
#let numberer(o, n) = context {
  if o.mode == "report" { chapter-prefixed(n, here()) } else { str(n) }
}
#let number-at(o, target) = {
  let c = if target.func() == math.equation {
    counter(math.equation)
  } else { counter(figure.where(kind: target.kind)) }
  let n = c.at(target.location()).first()
  n = if o.mode == "report" and not (target.func() == figure and target.kind == "question") {
    chapter-prefixed(n, target.location())
  } else { str(n) }
  if target.func() == math.equation { "(" + n + ")" } else { n }
}
#let default-supplement(o, target) = if target.func() == figure and target.kind == "question" {
  o.labels.question
} else if target.func() == figure and target.kind == "theorem" {
  o.labels.at(target.body.value.kind)
} else { target.supplement }
// Outline prefix, such as "Figure 2.1", numbered at the element rather than the outline.
#let entry-prefix(o, target) = {
  let supplement = default-supplement(o, target)
  let number = number-at(o, target)
  if supplement in (none, [], "") { [#number] } else { [#supplement #number] }
}
#let table-columns(it) = if type(it.columns) == int {
  (auto,) * it.columns
} else if type(it.columns) == array {
  it.columns
} else { (it.columns,) }
#let fixed-track(track, available) = if type(track) == length {
  track
} else if type(track) == ratio {
  track * available
} else if type(track) == relative {
  track.ratio * available + track.length
} else { none }
#let horiz-inset(inset, default-x) = if type(inset) == length {
  2 * inset
} else if type(inset) == dictionary {
  let fallback = inset.at("x", default: inset.at("rest", default: default-x))
  let left = inset.at("left", default: fallback)
  let right = inset.at("right", default: fallback)
  (if type(left) == length { left } else { default-x }) + (
    if type(right) == length { right } else { default-x }
  )
} else { 2 * default-x }
#let table-cells(children) = {
  let out = ()
  for child in children {
    if child.func() in (table.header, table.footer) {
      out += table-cells(child.children)
    } else if child.func() not in (table.hline, table.vline) {
      out.push(child)
    }
  }
  out
}
// Minimum width needed so neither fixed columns nor unbreakable tokens in auto/fr
// columns overflow `available`. Normal wrappable cells stay below `available`.
#let min-table-width(it, available) = {
  let columns = table-columns(it)
  let ncols = columns.len()
  if ncols == 0 { return zero }
  let gutter = it.at("column-gutter", default: ())
  let gutters = if type(gutter) == array { gutter } else {
    (gutter,) * calc.max(ncols - 1, 0)
  }
  let resolve-gutter(g) = {
    let value = fixed-track(g, available)
    if value == none { zero } else { value }
  }
  let gutter-widths = gutters.slice(0, calc.min(gutters.len(), calc.max(ncols - 1, 0)))
    .map(resolve-gutter)
  let gutter-sum = gutter-widths.sum(default: zero)
  let default-x = table-body-inset.x
  let table-x = if it.has("inset") { horiz-inset(it.inset, default-x) } else { 2 * default-x }
  let col-min = (zero,) * ncols
  let spanned = ()
  let occupied = ()
  let (row, col) = (0, 0)
  for cell in table-cells(it.children) {
    while (row, col) in occupied {
      col += 1
      if col >= ncols { col = 0; row += 1 }
    }
    let is-cell = cell.func() == table.cell
    let x = if is-cell and cell.has("x") and cell.x != auto { cell.x } else { col }
    let y = if is-cell and cell.has("y") and cell.y != auto { cell.y } else { row }
    let cspan = if is-cell { calc.min(cell.at("colspan", default: 1), ncols - x) } else { 1 }
    let rspan = if is-cell { cell.at("rowspan", default: 1) } else { 1 }
    for dy in range(rspan) {
      for dx in range(cspan) {
        if dy > 0 or dx > 0 { occupied.push((y + dy, x + dx)) }
      }
    }
    let body = if is-cell { cell.body } else { cell }
    let cell-x = if is-cell and cell.has("inset") and cell.inset != auto {
      horiz-inset(cell.inset, default-x)
    } else { table-x }
    let needed = min-inline-width(body) + cell-x
    if cspan == 1 {
      col-min.at(x) = calc.max(col-min.at(x), needed)
    } else {
      spanned.push((start: x, span: cspan, width: needed))
    }
    col = x + cspan
    if col >= ncols { col = 0; row += 1 }
  }
  for entry in spanned {
    let span-gutters = gutter-widths.slice(
      entry.start, calc.min(entry.start + entry.span - 1, gutter-widths.len()),
    ).sum(default: zero)
    let current = range(entry.start, entry.start + entry.span).map(j => {
      let fixed = fixed-track(columns.at(j), available)
      if fixed != none { fixed } else { col-min.at(j) }
    }).sum(default: zero) + span-gutters
    if entry.width > current {
      let extra = (entry.width - current) / entry.span
      for j in range(entry.start, entry.start + entry.span) {
        if fixed-track(columns.at(j), available) == none { col-min.at(j) += extra }
      }
    }
  }
  let (fixed-sum, auto-sum, fr-total) = (zero, zero, 0.0)
  for (j, track) in columns.enumerate() {
    let fixed = fixed-track(track, available)
    if fixed != none {
      fixed-sum += fixed
    } else if type(track) == fraction {
      fr-total += track / 1fr
    } else {
      auto-sum += col-min.at(j)
    }
  }
  let fr-needed = zero
  if fr-total > 0 {
    for (j, track) in columns.enumerate() {
      if type(track) == fraction and track > 0fr {
        fr-needed = calc.max(fr-needed, col-min.at(j) * (fr-total / (track / 1fr)))
      }
    }
  }
  calc.max(fixed-sum + gutter-sum, fixed-sum + gutter-sum + auto-sum + fr-needed)
}
#let figure-style(o, body) = {
  let figure-numbering = n => numberer(o, n)
  let equation-numbering = n => [(#numberer(o, n))]
  set figure(numbering: figure-numbering, gap: caption-gap)
  set figure.caption(separator: [. ])
  set math.equation(numbering: equation-numbering, number-align: right)
  set table(
    stroke: (x, y) => (bottom: if y == 0 { hairline + monash-black }),
    inset: (x, y) => if y == 0 { table-header-inset } else { table-body-inset },
    align: (x, y) => if x == 0 { left } else { right },
  )
  show table.cell: set text(top-edge: body-top-edge, bottom-edge: body-bottom-edge)
  show table: it => {
    set text(
      size: scaled(o, label-size), hyphenate: false,
      top-edge: body-top-edge, bottom-edge: body-bottom-edge,
    )
    set par(justify: false)
    if it.has("label") and it.label == <monash-three-line-table> { it } else {
      let fields = it.fields()
      let children = fields.remove("children")
      // The label stays on the original element, so it remains queryable and linkable.
      let _ = fields.remove("label", default: none)
      let styled = [#table(
        ..fields,
        table.hline(stroke: table-rule + monash-black),
        ..children,
        table.hline(stroke: table-rule + monash-black),
      )<monash-three-line-table>]
      // Normal wrappable cells wrap at the text width. Fixed widths or unbreakable
      // tokens wider than the text column shrink the table to fit cleanly.
      layout(size => {
        let needed = min-table-width(it, size.width)
        let fitted = if size.width > zero and needed > size.width {
          let wide = block(width: needed, styled)
          let actual = calc.max(needed, measure(wide).width)
          let ratio = size.width / actual * full
          scale(x: ratio, y: ratio, reflow: true, wide)
        } else { styled }
        align(center, fitted)
      })
    }
  }
  show figure.where(kind: table): set figure.caption(position: top)
  // Long tables continue on the next page; the caption stays above the first part.
  show figure.where(kind: table): set block(breakable: true)
  show figure.where(kind: table): set figure(gap: table-caption-gap)
  // Extra space above in-flow figures only; a floating figure leaves none behind.
  let above(space) = it => { if it.placement == none { v(space) }; it }
  show figure.where(kind: table): above(table-above-extra)
  show figure.where(kind: image): above(figure-above-extra)
  show math.equation.where(block: true): it => {
    set text(size: scaled(o, equation-size))
    block(
      above: zero, below: zero,
      inset: (
        top: if o.mode == "report" { equation-top-report } else { equation-top-assignment },
        bottom: equation-inset,
      ),
      it,
    )
  }
  show figure.where(kind: raw): set figure(supplement: o.labels.listing)
  show figure.where(kind: raw): above(code-figure-above)
  show figure.caption: it => context {
    set align(center)
    let caption-size = scaled(o, caption-size)
    set text(size: caption-size, top-edge: body-top-edge, bottom-edge: body-bottom-edge)
    if it.numbering != none {
      let supplement = if it.supplement != none { [#it.supplement ] }
      text(font: o.heading-font, size: caption-size, weight: "bold", fill: o.accent)[
        #supplement#it.counter.display(it.numbering).]
      [ ]
    }
    it.body
  }
  // Native ref and outline entries evaluate contextual numbering where they appear.
  // Resolve both counters at the target, including references across chapters.
  let ours(target) = target != none and (
    target.func() == math.equation and target.numbering == equation-numbering
    or target.func() == figure and (
      target.kind in ("theorem", "question") or target.numbering == figure-numbering
    )
  )
  show ref: it => context {
    let targets = query(it.target)
    let target = targets.at(0, default: none)
    if it.form == "normal" and targets.len() == 1 and ours(target) {
      let supplement = if it.supplement == auto { default-supplement(o, target) } else if (
        type(it.supplement) == function
      ) { it.supplement(target) } else { it.supplement }
      let prefix = if supplement != none and supplement != [] { [#supplement~] } else { [] }
      link(target.location(), [#prefix#number-at(o, target)])
    } else { it }
  }
  show outline.entry: it => if ours(it.element) and it.element.numbering != none {
    link(it.element.location(), it.indented(entry-prefix(o, it.element), it.inner()))
  } else { it }
  show figure.where(kind: "question"): show-question
  show figure.where(kind: "theorem"): show-statement
  body
}
