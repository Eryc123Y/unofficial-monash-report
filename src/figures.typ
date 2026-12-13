#import "design.typ": *
#import "question.typ": show-question
#import "theorems.typ": show-statement, chapter-prefixed
#import "inline.typ": break-long-token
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
  (auto,) * calc.max(it.columns, 1)
} else if type(it.columns) == array {
  if it.columns.len() == 0 { (auto,) } else { it.columns }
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
#let padded-gutters(it, ncols, available) = {
  let count = calc.max(ncols - 1, 0)
  let gutter = it.at("column-gutter", default: ())
  let raw = if type(gutter) == array { gutter } else { (gutter,) * count }
  let resolve(g) = {
    let value = fixed-track(g, available)
    if value == none { zero } else { value }
  }
  let widths = raw.slice(0, calc.min(raw.len(), count)).map(resolve)
  widths + (zero,) * calc.max(count - widths.len(), 0)
}
// Width needed by explicit fixed column tracks and gutters alone.
#let fixed-width(it, available) = {
  let columns = table-columns(it)
  let gutters = padded-gutters(it, columns.len(), available)
  let fixed = columns.map(track => {
    let value = fixed-track(track, available)
    if value == none { zero } else { value }
  })
  (fixed + gutters).sum(default: zero)
}
// Per-column track budgets used to insert soft breaks only into overflowing cell tokens.
#let column-plan(it, available) = {
  let columns = table-columns(it)
  let ncols = columns.len()
  let gutters = padded-gutters(it, ncols, available)
  let gutter-sum = gutters.sum(default: zero)
  let (fixed-sum, auto-count, fr-total) = (zero, 0, 0.0)
  for track in columns {
    let fixed = fixed-track(track, available)
    if fixed != none {
      fixed-sum += fixed
    } else if type(track) == fraction {
      fr-total += track / 1fr
    } else {
      auto-count += 1
    }
  }
  let rem = calc.max(zero, available - fixed-sum - gutter-sum)
  let widths = columns.map(track => {
    let fixed = fixed-track(track, available)
    if fixed != none {
      fixed
    } else if type(track) == fraction and fr-total > 0 {
      rem * (track / 1fr) / (fr-total + auto-count)
    } else {
      rem / calc.max(1, auto-count + if fr-total > 0 { 1 } else { 0 })
    }
  })
  let default-x = table-body-inset.x
  let table-x = if it.has("inset") { horiz-inset(it.inset, default-x) } else { 2 * default-x }
  (ncols: ncols, widths: widths, gutters: gutters, table-x: table-x, default-x: default-x)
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
      // Auto and fractional columns wrap unbreakable tokens inside each cell so
      // multi-page tables paginate natively at full size. Only explicit fixed widths
      // wider than the text column scale the whole table.
      layout(size => {
        let fitted = if size.width > zero and fixed-width(it, size.width) > size.width {
          let ratio = size.width / measure(styled).width * full
          scale(x: ratio, y: ratio, reflow: true, styled)
        } else if size.width > zero {
          let plan = column-plan(it, size.width)
          show table.cell: cell => {
            let start = calc.min(cell.x, plan.ncols - 1)
            let end = calc.min(start + cell.colspan, plan.ncols)
            let span-w = plan.widths.slice(start, end).sum(default: size.width)
            let span-g = plan.gutters.slice(
              start, calc.max(start, end - 1),
            ).sum(default: zero)
            let cell-x = if cell.has("inset") and cell.inset != auto {
              horiz-inset(cell.inset, plan.default-x)
            } else { plan.table-x }
            let budget = calc.max(min-cell-budget, span-w + span-g - cell-x)
            show regex("[^ \t\r\n]+"): tok => context break-long-token(tok, budget)
            cell
          }
          styled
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
    block(sticky: it.position == top, width: full, above: zero, below: zero)[
      #if it.numbering != none {
        let supplement = if it.supplement != none { [#it.supplement ] }
        text(font: o.heading-font, size: caption-size, weight: "bold", fill: o.accent)[
          #supplement#it.counter.display(it.numbering).]
        [ ]
      }#it.body
    ]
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
