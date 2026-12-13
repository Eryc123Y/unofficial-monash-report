#import "design.typ": zero, table-body-inset, min-cell-budget
#import "inline.typ": sanitize-head
#let table-columns(it) = if type(it.columns) == int {
  (auto,) * calc.max(it.columns, 1)
} else if type(it.columns) == array {
  if it.columns.len() == 0 { (auto,) } else { it.columns }
} else { (it.columns,) }
#let fixed-track(track, available) = if type(track) == length {
  track.to-absolute()
} else if type(track) == ratio {
  track * available
} else if type(track) == relative {
  track.ratio * available + track.length.to-absolute()
} else { none }
#let horiz-inset(inset, default-x) = if type(inset) == length {
  2 * inset.to-absolute()
} else if type(inset) == dictionary {
  let fallback = inset.at("x", default: inset.at("rest", default: default-x))
  let left = inset.at("left", default: fallback)
  let right = inset.at("right", default: fallback)
  (if type(left) == length { left.to-absolute() } else { default-x }) + (
    if type(right) == length { right.to-absolute() } else { default-x }
  )
} else { 2 * default-x }
// Typst repeats the last supplied gutter for remaining gaps; empty defaults to zero.
#let padded-gutters(it, ncols, available) = {
  let count = calc.max(ncols - 1, 0)
  let gutter = it.at("column-gutter", default: ())
  let raw = if type(gutter) == array { gutter } else { (gutter,) * count }
  let resolve(g) = {
    let value = fixed-track(g, available)
    if value == none { zero } else { value }
  }
  let widths = raw.slice(0, calc.min(raw.len(), count)).map(resolve)
  let pad = if widths.len() > 0 { widths.last() } else { zero }
  widths + (pad,) * calc.max(count - widths.len(), 0)
}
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
// Cap overflowing `auto` tracks in mixed `auto`+`fr` tables (including multi-column
// auto and fr spans) and return resolved tracks plus measured column widths.
#let resolve-mixed-columns(it, columns, gutters, table-x, default-x, available) = {
  let ncols = columns.len()
  let (fixed-sum, auto-count, fr-count, fr-total) = (zero, 0, 0, 0.0)
  for track in columns {
    let fixed = fixed-track(track, available)
    if fixed != none {
      fixed-sum += fixed
    } else if type(track) == fraction {
      fr-count += 1
      fr-total += track / 1fr
    } else { auto-count += 1 }
  }
  if auto-count == 0 or fr-total <= 0 { return (columns: columns, nat: none) }
  let rem = calc.max(zero, available - fixed-sum - gutters.sum(default: zero))
  let nat = (zero,) * ncols
  let fr-span-need = zero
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
    let w = measure(sanitize-head(body)).width + cell-x
    if cspan == 1 {
      nat.at(x) = calc.max(nat.at(x), w)
    } else {
      let span-tracks = columns.slice(x, x + cspan)
      let span-g = gutters.slice(x, x + cspan - 1).sum(default: zero)
      if span-tracks.all(t => type(t) == fraction and t > 0fr) {
        let span-f = span-tracks.map(t => t / 1fr).sum()
        fr-span-need = calc.max(fr-span-need, calc.max(zero, w - span-g) * (fr-total / span-f))
      } else {
        let span-fixed = span-tracks.map(t => {
          let f = fixed-track(t, available)
          if f == none { zero } else { f }
        }).sum(default: zero)
        let auto-idx = range(x, x + cspan).filter(j => {
          let t = columns.at(j)
          fixed-track(t, available) == none and type(t) != fraction
        })
        if auto-idx.len() > 0 {
          let each = calc.max(zero, w - span-g - span-fixed) / auto-idx.len()
          for j in auto-idx { nat.at(j) = calc.max(nat.at(j), each) }
        }
      }
    }
    col = x + cspan
    if col >= ncols { col = 0; row += 1 }
  }
  let (fr-nat, auto-sum) = (fr-span-need, zero)
  for (j, track) in columns.enumerate() {
    if type(track) == fraction and track > 0fr {
      fr-nat = calc.max(fr-nat, nat.at(j) * (fr-total / (track / 1fr)))
    } else if fixed-track(track, available) == none { auto-sum += nat.at(j) }
  }
  if auto-sum + fr-nat <= rem { return (columns: columns, nat: nat) }
  let fr-reserve = calc.min(fr-nat, rem * fr-count / (auto-count + fr-count))
  let auto-pool = calc.max(min-cell-budget * auto-count, rem - fr-reserve)
  let auto-share = auto-pool / auto-count
  let (used-small, wide-count) = (zero, 0)
  for (j, track) in columns.enumerate() {
    if fixed-track(track, available) == none and type(track) != fraction {
      if nat.at(j) <= auto-share { used-small += nat.at(j) } else { wide-count += 1 }
    }
  }
  let wide-cap = if wide-count > 0 {
    calc.max(min-cell-budget, (auto-pool - used-small) / wide-count)
  } else { auto-share }
  let resolved = columns.enumerate().map(((j, track)) => {
    let is-auto = fixed-track(track, available) == none and type(track) != fraction
    if is-auto and nat.at(j) > auto-share { wide-cap } else { track }
  })
  (columns: resolved, nat: nat)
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
// Per-column track budgets, allocating fr tracks strictly proportionally (fr / fr-total)
// after subtracting fixed tracks, gutters, and any remaining auto columns.
#let column-plan(columns, nat, gutters, table-x, default-x, available) = {
  let ncols = columns.len()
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
  let auto-used = if nat != none {
    columns.enumerate().map(((j, track)) => {
      if fixed-track(track, available) == none and type(track) != fraction {
        nat.at(j)
      } else { zero }
    }).sum(default: zero)
  } else { zero }
  let fr-pool = calc.max(zero, rem - auto-used)
  let widths = columns.enumerate().map(((j, track)) => {
    let fixed = fixed-track(track, available)
    if fixed != none {
      fixed
    } else if type(track) == fraction and fr-total > 0 {
      fr-pool * ((track / 1fr) / fr-total)
    } else if nat != none {
      calc.min(nat.at(j), rem)
    } else {
      rem / calc.max(1, auto-count)
    }
  })
  (ncols: ncols, widths: widths, gutters: gutters, table-x: table-x, default-x: default-x)
}
