#import "design.typ": zero, footnote-probe-height, footnote-probe-threshold, tiling-pad
#import "design.typ": probe-unit, probe-em
#import "ast.typ": *
#let has-hidden-footnote(node) = {
  let probe = {
    show box: it => if it.has("label") and it.label == <monash-fn-probe> {
      it
    } else { it.at("body", default: none) }
    show block: it => it.at("body", default: none)
    show rect: it => it.at("body", default: none)
    show square: it => it.at("body", default: none)
    show circle: it => it.at("body", default: none)
    show ellipse: it => it.at("body", default: none)
    show pad: it => it.body
    show scale: it => it.body
    show move: it => it.body
    show place: it => it.body
    show rotate: it => it.body
    show hide: it => it.body
    show footnote: [#box(width: zero, height: footnote-probe-height)[]<monash-fn-probe>]
    node
  }
  let base = {
    show box: it => it.at("body", default: none)
    show block: it => it.at("body", default: none)
    show rect: it => it.at("body", default: none)
    show square: it => it.at("body", default: none)
    show circle: it => it.at("body", default: none)
    show ellipse: it => it.at("body", default: none)
    show pad: it => it.body
    show scale: it => it.body
    show move: it => it.body
    show place: it => it.body
    show rotate: it => it.body
    show hide: it => it.body
    show footnote: none
    node
  }
  measure(probe).height - measure(base).height > footnote-probe-threshold
}
// Extract pure unstyled UTF-8 text from a live context at its real location via
// sandboxed `measure()`, preserving live counters and native glyph/script rendering.
#let extract-plain-text(node, sz, full-sz) = {
  let non-text = measure({
    show footnote: none
    show underline: line(length: probe-unit)
    show strike: line(length: probe-unit)
    show overline: line(length: probe-unit)
    show highlight: line(length: probe-unit)
    show sub: line(length: probe-unit)
    show super: line(length: probe-unit)
    show regex("(?s).+"): none
    node
  })
  if non-text.width > zero or non-text.height > zero { return none }
  let (f, s, c, w, st) = (text.font, text.size, text.fill, text.weight, text.style)
  let (tr, sp, sr) = (text.tracking, text.spacing, text.stretch)
  let stats = measure({
    show footnote: none
    show regex("(?s).+"): it => context {
      let same = (
        text.font == f and text.size == s and text.fill == c and text.weight == w
        and text.style == st and text.tracking == tr and text.spacing == sp and text.stretch == sr
      )
      box(
        width: if same { probe-unit } else { 2 * probe-unit },
        height: bytes(it.text).len() * probe-unit,
      )
    }
    node
  })
  let n-nodes = int(calc.round(stats.width / probe-unit))
  let n-bytes = int(calc.round(stats.height / probe-unit))
  if n-nodes == 0 and n-bytes == 0 and sz.width == zero and sz.height == zero { return [] }
  if n-nodes != 1 or n-bytes <= 0 or n-bytes > 256 { return none }
  let out = ()
  let i = 0
  while i < n-bytes {
    let chunk = measure({
      show footnote: none
      show regex("(?s).+"): it => {
        let bs = bytes(it.text)
        let b0 = bs.at(i, default: 0)
        let b1 = bs.at(i + 1, default: 0)
        let b2 = bs.at(i + 2, default: 0)
        let b3 = bs.at(i + 3, default: 0)
        box(width: (b0 + b1 * 256) * probe-unit, height: (b2 + b3 * 256) * probe-unit)
      }
      node
    })
    let wv = int(calc.round(chunk.width / probe-unit))
    let hv = int(calc.round(chunk.height / probe-unit))
    let vals = (calc.rem(wv, 256), calc.quo(wv, 256), calc.rem(hv, 256), calc.quo(hv, 256))
    for k in range(4) {
      if i + k < n-bytes { out.push(vals.at(k)) }
    }
    i += 4
  }
  let s-val = str(bytes(out))
  let check-sz = measure(text(s-val))
  let check-full = measure({
    set text(top-edge: "ascender", bottom-edge: "descender")
    text(s-val)
  })
  if check-sz == sz and check-full == full-sz { text(s-val) } else { none }
}
// Render a live context node in running furniture (including inside math) without
// letting hidden footnotes enter `query(footnote)` or inflate `counter(footnote)`.
#let safe-live-context(node, wrap: x => x) = context {
  if not has-hidden-footnote(node) { return node }
  let body = { show footnote: none; node }
  let sz = measure(body)
  let above = measure({ set text(top-edge: "ascender", bottom-edge: "baseline"); body })
  let full-sz = measure({ set text(top-edge: "ascender", bottom-edge: "descender"); body })
  let plain = extract-plain-text(node, sz, full-sz)
  if plain != none { return plain }
  if full-sz.width > zero and full-sz.height > zero {
    let (f, c, w, st) = (text.font, text.fill, text.weight, text.style)
    let (tr, sp, sr) = (text.tracking, text.spacing, text.stretch)
    let (te, be) = (text.top-edge, text.bottom-edge)
    let expand = full-sz.height > sz.height or full-sz.width > sz.width
    let box-w = if expand { full-sz.width } else { sz.width }
    let box-h = if expand { full-sz.height } else { sz.height }
    let eff-size = probe-em.to-absolute()
    let tile-w = box-w + tiling-pad
    let tile-h = box-h + tiling-pad
    box(
      width: box-w, height: sz.height,
      place(top + left, dy: if expand { sz.height - above.height } else { zero }, box(
        width: box-w, height: box-h,
        fill: tiling(size: (tile-w, tile-h), relative: "self", {
          set text(
            font: f, size: eff-size, fill: c, weight: w, style: st, tracking: tr, spacing: sp,
            stretch: sr,
            top-edge: if expand { "ascender" } else { te },
            bottom-edge: if expand { "descender" } else { be },
          )
          show footnote: none
          wrap(node)
        }),
      )),
    )
  }
}
#let math-body-funcs = (
  math.lr, math.underline, math.overline, math.cancel,
  math.limits, math.scripts, math.mid, math.stretch,
)
#let math-annot-funcs = (
  math.underbrace, math.overbrace, math.underbracket, math.overbracket,
  math.underparen, math.overparen, math.undershell, math.overshell,
)
#let take-slot(slots, idx) = {
  let val = slots.at(idx, default: none)
  (if val != none { val } else { [] }, idx + 1)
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
#let sanitize-leaf(node) = if node.func() in safe-leaves {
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
} else if node.func() == raw {
  let fields = node.fields()
  let source = fields.remove("text")
  let _ = fields.remove("label", default: none)
  raw(..fields, source)
} else if node.func() == metadata {
  if node.has("label") { [] } else { node }
} else { none }
// Recursively strip footnotes, labels, context closures, and counter/state updates
// inside math ASTs while preserving mathematical structure and labeled leaves.
#let sanitize-math(node, slots, idx, keep-ctx: false) = {
  let rec(n, s, i) = sanitize-math(n, s, i, keep-ctx: keep-ctx)
  if type(node) != content or node == [] {
    (node, idx)
  } else if node.func() in stateful-funcs {
    ([], idx)
  } else if node.func() == context-func {
    if keep-ctx { (safe-live-context(node), idx) } else { take-slot(slots, idx) }
  } else if node.func() == sequence-func {
    let (items, next) = map-seq(node.children, rec, slots, idx)
    (items.join(), next)
  } else if node.func() == styled-func {
    if node.has("label") or has-unsafe(node.child) {
      rec(node.child, slots, idx)
    } else { (node, idx) }
  } else if not has-unsafe(node) {
    (node, idx)
  } else if sanitize-leaf(node) != none {
    (sanitize-leaf(node), idx)
  } else if node.func() == math.root {
    let index = node.at("index", default: none)
    let (c-idx, i1) = if index != none { rec(index, slots, idx) } else { (none, idx) }
    let (c-rad, i2) = rec(node.radicand, slots, i1)
    (math.root(c-idx, c-rad), i2)
  } else if node.func() == math.frac {
    let (c-num, i1) = rec(node.num, slots, idx)
    let (c-den, i2) = rec(node.denom, slots, i1)
    (math.frac(c-num, c-den), i2)
  } else if node.func() == math.binom {
    let (c-up, i1) = rec(node.upper, slots, idx)
    let (c-lo, i2) = map-seq(node.lower, rec, slots, i1)
    (math.binom(c-up, ..c-lo), i2)
  } else if node.func() == math.attach {
    let fields = node.fields()
    let (base, cur) = rec(fields.remove("base"), slots, idx)
    let _ = fields.remove("label", default: none)
    let clean = (:)
    for (k, v) in fields {
      let (cv, next) = rec(v, slots, cur)
      clean.insert(k, cv)
      cur = next
    }
    (math.attach(base, ..clean), cur)
  } else if node.func() == math.accent {
    let fields = node.fields()
    let (base, next) = rec(fields.remove("base"), slots, idx)
    let acc = fields.remove("accent")
    let _ = fields.remove("label", default: none)
    (math.accent(base, acc, ..fields), next)
  } else if node.func() in math-body-funcs {
    let fn = node.func()
    let fields = node.fields()
    let (inner, next) = rec(fields.remove("body"), slots, idx)
    let _ = fields.remove("label", default: none)
    (fn(..fields, inner), next)
  } else if node.func() in math-annot-funcs {
    let fn = node.func()
    let (body, i1) = rec(node.body, slots, idx)
    let annot = node.at("annotation", default: none)
    let (c-ann, i2) = if annot != none { rec(annot, slots, i1) } else { (none, i1) }
    (fn(body, c-ann), i2)
  } else if node.func() in (math.vec, math.cases) {
    let fn = node.func()
    let fields = node.fields()
    let (items, next) = map-seq(fields.remove("children"), rec, slots, idx)
    let _ = fields.remove("label", default: none)
    (fn(..fields, ..items), next)
  } else if node.func() == math.mat {
    let fields = node.fields()
    let rows = fields.remove("rows")
    let _ = fields.remove("label", default: none)
    let (clean-rows, cur) = ((), idx)
    for row in rows {
      let (items, next) = map-seq(row, rec, slots, cur)
      clean-rows.push(items)
      cur = next
    }
    (math.mat(..fields, ..clean-rows), cur)
  } else if node.func() == math.class {
    let (inner, next) = rec(node.body, slots, idx)
    (math.class(node.class, inner), next)
  } else if node.func() == math.op {
    let fields = node.fields()
    let (inner, next) = rec(fields.remove("text"), slots, idx)
    let _ = fields.remove("label", default: none)
    (math.op(..fields, inner), next)
  } else if node.func() in inline-wrappers {
    let fn = node.func()
    let fields = node.fields()
    let inner = fields.remove("body")
    let _ = fields.remove("label", default: none)
    let (clean, next) = rec(inner, slots, idx)
    (fn(..fields, clean), next)
  } else if node.has("body") {
    rec(node.body, slots, idx)
  } else {
    ([], idx)
  }
}
