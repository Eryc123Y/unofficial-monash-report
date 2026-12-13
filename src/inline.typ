#import "design.typ": zero, hairline
#let inline-wrappers = (emph, strong, underline, strike, overline, smallcaps, sub, super)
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
} else if node.func() in ([ ].func(), linebreak, parbreak) {
  ((space: true),)
} else if node.func() == text and node.has("text") {
  inline-tokens(node.text, wrap: wrap)
} else if node.func() in inline-wrappers {
  let fn = node.func()
  let fields = node.fields()
  let inner = fields.remove("body")
  inline-tokens(inner, wrap: x => wrap(fn(..fields, x)))
} else if node.func() == link {
  let dest = node.dest
  inline-tokens(node.body, wrap: x => wrap(link(dest, x)))
} else if node.func() == raw and not node.block {
  let fields = node.fields()
  let source = fields.remove("text")
  inline-tokens(source, wrap: x => wrap(raw(..fields, x)))
} else if node.has("children") {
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
// Split a word group at breakable hyphen/slash boundaries into unbreakable runs.
#let unbreakable-runs(group) = {
  let runs = ()
  let current = ()
  for token in group {
    if token.text == none {
      current.push(token)
    } else {
      let pieces = token.text.matches(regex("[^-/]+[-/]?|[-/]")).map(m => m.text)
      for (i, piece) in pieces.enumerate() {
        current.push((content: (token.wrap)(piece), text: piece, wrap: token.wrap))
        if i + 1 < pieces.len() { runs.push(current); current = () }
      }
    }
  }
  if current.len() > 0 { runs.push(current) }
  runs
}
// Minimum width needed so no unbreakable token or atom inside `node` overflows.
#let min-inline-width(node) = {
  let widest = zero
  for group in word-groups(node) {
    for run in unbreakable-runs(group) {
      if run.len() == 1 and run.first().text == none {
        let item = run.first().content
        let width = if item.func() in (list.item, enum.item) {
          min-inline-width(item.body)
        } else if item.has("child") and (
          measure(width: hairline, item).height > measure(item).height
        ) {
          let base = measure(item.child).width
          let scale-x = if base > zero { measure(item).width / base } else { 1.0 }
          min-inline-width(item.child) * scale-x
        } else {
          measure(item).width
        }
        widest = calc.max(widest, width)
      } else {
        widest = calc.max(widest, measure(render-group(run)).width)
      }
    }
  }
  widest
}
