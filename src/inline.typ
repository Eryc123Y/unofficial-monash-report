#import "design.typ": zero
#import "sanitize.typ": sequence-func, stateful-funcs, inline-wrappers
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
// Tag probe strings measured inside `show text` so they bypass recursion without
// leaving any internal label in the rendered document.
#let probe-text(s) = [#text(s)<monash-soft-broken>]
#let wrapped-lines(s, budget) = {
  let one = measure(probe-text("A")).height
  let step = measure([#probe-text("A")\ #probe-text("A")]).height - one
  let h = measure(width: budget, probe-text(s)).height
  if step <= zero { 1 } else { 1 + calc.round((h - one) / step) }
}
// Break only indivisible runs wider than `budget`, keeping native CJK breaks intact.
#let fix-segment(seg, budget) = {
  let sw = measure(probe-text(seg)).width
  if budget <= zero or sw <= budget { return seg }
  let lines = wrapped-lines(seg, budget)
  if lines <= 1 { return seg.clusters().join("\u{200b}") }
  if lines >= calc.ceil(sw / budget) { return seg }
  let cs = seg.clusters()
  if cs.len() <= 2 { return cs.join("\u{200b}") }
  let mid = calc.quo(cs.len(), 2)
  fix-segment(cs.slice(0, mid).join(), budget) + fix-segment(cs.slice(mid).join(), budget)
}
// Insert soft break opportunities into one overflowing token, preserving hyphen/slash
// breaks when they suffice and falling back to cluster breaks otherwise.
#let break-long-str(s, budget) = {
  let w = measure(probe-text(s)).width
  if budget <= zero or w <= budget { return s }
  let segs = s.matches(regex("[^-/]+[-/]?|[-/]")).map(m => m.text)
  let out = segs.map(seg => fix-segment(seg, budget)).join(default: "")
  if wrapped-lines(out, budget) < calc.ceil(w / budget) {
    s.clusters().join("\u{200b}")
  } else { out }
}
// Measure each text node in its actual styled font and slice only overflowing tokens,
// leaving surrounding multi-word text contiguous so user show rules keep matching.
#let soft-break-text(it, budget) = {
  let s = it.text
  if budget <= zero or s.contains("\u{200b}") or measure(probe-text(s)).width <= budget {
    return it
  }
  let out = ()
  let cursor = 0
  let changed = false
  for m in s.matches(regex("[^ \t\r\n]+")) {
    if measure(probe-text(m.text)).width > budget {
      let rep = break-long-str(m.text, budget)
      if rep != m.text {
        if m.start > cursor { out.push(s.slice(cursor, m.start)) }
        out.push(rep)
        cursor = m.end
        changed = true
      }
    }
  }
  if not changed { it } else {
    if cursor < s.len() { out.push(s.slice(cursor)) }
    out.join()
  }
}
