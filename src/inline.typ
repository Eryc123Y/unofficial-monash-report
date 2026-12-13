#import "design.typ": zero, monash-black
#let sequence-func = [].func()
#let styled-func = text(fill: monash-black)[].func()
#let inline-wrappers = (emph, strong, underline, strike, overline, smallcaps, sub, super)
#let has-footnote(node) = if type(node) != content or node == [] {
  false
} else if node.func() == footnote {
  true
} else if node.func() == sequence-func {
  node.children.any(has-footnote)
} else if node.func() == styled-func {
  has-footnote(node.child)
} else if node.func() in inline-wrappers or node.func() == link {
  has-footnote(node.body)
} else {
  false
}
// Remove footnotes and labels before measuring or rendering running-head content.
#let sanitize-head(node) = if type(node) != content or node == [] {
  node
} else if node.func() == footnote {
  []
} else if node.func() == sequence-func {
  node.children.map(sanitize-head).join()
} else if node.func() == styled-func {
  if has-footnote(node.child) { sanitize-head(node.child) } else { node }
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
} else if node.func() == math.equation and node.has("label") {
  let fields = node.fields()
  let inner = fields.remove("body")
  let _ = fields.remove("label", default: none)
  math.equation(..fields, inner)
} else if node.func() == text and node.has("text") and node.has("label") {
  text(node.text)
} else {
  node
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
} else if node.func() == footnote {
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
// Insert soft zero-width break opportunities only when Typst's own layout cannot
// wrap `tok` inside `budget` (leaving CJK and normally breakable words intact).
#let break-long-token(tok, budget) = {
  let w = measure(tok).width
  if budget <= zero or w <= budget { return tok }
  let one-h = measure(tok).height
  let wrapped-h = measure(width: budget, tok).height
  let est-lines = calc.ceil(w / budget)
  if wrapped-h > one-h * 1.1 and wrapped-h >= one-h * calc.max(1, est-lines - 1) {
    return tok
  }
  let segs = tok.text.matches(regex("[^-/]+[-/]?|[-/]")).map(m => m.text)
  let out = segs.map(seg => {
    let sw = measure(seg).width
    if sw <= budget {
      seg
    } else {
      let sh = measure(seg).height
      let swh = measure(width: budget, seg).height
      let sl = calc.ceil(sw / budget)
      if swh <= sh * 1.1 or swh < sh * calc.max(1, sl - 1) {
        seg.clusters().join("\u{200b}")
      } else { seg }
    }
  }).join(default: "")
  let after-h = measure(width: budget, out).height
  if after-h <= one-h * 1.1 or after-h < one-h * calc.max(1, est-lines - 1) {
    tok.text.clusters().join("\u{200b}")
  } else { out }
}
