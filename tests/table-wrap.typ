// Tables wrap normal text ragged, break unbreakable runs inside auto/fr cells
// (including first/middle hyphen/slash runs), keep mixed auto+fr tracks visible,
// resolve em lengths, repeat short column-gutter arrays, preserve user show rules,
// keep CJK at full size, and paginate multi-page tables natively.
#import "@preview/unofficial-monash-report:0.2.1": *
#import "../src/design.typ": test-wide-width, label-size, zero
#let mode = sys.inputs.at("mode", default: "assignment")
#show: if mode == "report" { report.with(title: [Tables]) } else {
  assignment.with(title: [Tables])
}
#let mark(name) = [#box(width: zero)#label(name)]
#table(
  columns: 2, table.header[Name][Description],
  [#mark("wrap-top")alpha], [#lorem(60)],
  [#mark("wrap-bottom")beta], [short#mark("wrap-right")],
  [#context assert.eq(par.justify, false)], [],
)
#figure(
  table(
    columns: 2, table.header[Name][Description],
    [#mark("figure-top")alpha], [#lorem(60)], [#mark("figure-bottom")beta], [short],
  ),
  caption: [Wrapping text in a figure.],
)
// Fixed widths wider than the text column still shrink to fit.
#table(
  columns: (test-wide-width / 2, test-wide-width / 2),
  [#mark("wide-left")Left], [Right#mark("wide-right")],
)
// Short column-gutter arrays repeat the last gutter value just like Typst does.
#table(
  columns: (140pt, 140pt, 140pt), column-gutter: (30pt,),
  [Left], [Middle], [Right#mark("short-gutter-right")],
)
#table(
  columns: (140pt, 140pt, 140pt), column-gutter: (30pt, 30pt),
  [Left], [Middle], [Right#mark("full-gutter-right")],
)
// Font-relative em tracks, gutters, and insets resolve cleanly against absolute widths.
#table(
  columns: (10em, 1fr), column-gutter: 1em,
  [Fixed em], [#("W" * 40)#mark("em-right")],
)
#table(columns: 2, inset: 1em, [First], [Second])
// Zero-width styled runs never trigger division by zero.
#table(columns: (50pt, 1fr), [#text(size: 0pt)[X] Hello there], [B])
// User text show rules stay intact on plain, narrow, mixed, and multi-word cells.
#[
  #show "New York": [#metadata((ny-replaced: true))NYC]
  #show "Internationalization rules": [#metadata((phrase-replaced: true))I18N]
  #table([New York])
  #table(columns: (1fr, 1fr), [New York #("W" * 35)#mark("ny-mix-end")], [B])
  #table(columns: (60pt, 1fr), [New York #("W" * 12)#mark("ny-narrow-end")], [B])
  #table(columns: (1fr, 1fr), [Internationalization rules #("W" * 35)#mark("phrase-end")], [B])
  #table(
    columns: (1fr, 1fr), align: left,
    [New York #("W" * 15)#strong[#("W" * 15)#mark("ny-join-end")]], [#mark("ny-join-right")RIGHT],
  )
]
// Link-joined unbreakable runs wrap cleanly without colliding with col 2.
#table(
  columns: (1fr, 1fr), align: left,
  [#("W" * 15)#link("https://example.org")[#("W" * 15)#mark("link-join-end")]],
  [#mark("link-join-right")RIGHT],
)
// Larger styled text inside a cell wraps against its own rendered size, not outer text size.
#table(
  columns: (1fr, 1fr), align: left,
  [#mark("large-top")#text(size: 20pt)[#("W" * 13)#mark("large-end")]],
  [#mark("large-right")RIGHT],
)
// Fixed-width unbreakable box (bare and inset-wrapped) in an auto column is not capped.
#table(
  columns: (auto, 1fr), align: left,
  [#mark("box-start")#box(width: 300pt, height: 24pt, stroke: 0.5pt)[Box]],
  [#mark("box-col2")#lorem(20)],
)
#table(
  columns: (auto, 1fr), align: left,
  [#box(inset: 30pt)[#mark("inset-inner")#box(width: 270pt, height: 30pt, stroke: 0.5pt)[END]]],
  [#mark("inset-col2")#lorem(40)],
)
// Styled font-relative em box inside an auto column resolves at its styled size.
#table(
  columns: (auto, 1fr), align: left,
  [#text(size: 20pt)[#box(width: 15em, height: 30pt, stroke: 0.5pt)[#mark("em-box-start")END]]],
  [#mark("em-box-col2")#lorem(30)],
)
// Styled wrapper mixing a 1em square with bold words or long tokens never squeezes col 2.
#table(
  columns: (auto, auto, 1fr), align: left,
  [#text(size: 12pt)[
    #square(size: 1em) *One* *Two* *Three* *Four* *Five* *Six*
    *Seven* *Eight* *Nine* *Ten* *Eleven* *Twelve*
  ]],
  [#mark("mixst-box")#box(width: 200pt, height: 30pt, stroke: 0.5pt)[BOX]],
  [#mark("mixst-ok")OK],
)
#table(
  columns: (auto, auto, 1fr), align: left,
  [#text(size: 12pt)[#square(size: 1em) #("W" * 50)]],
  [#mark("mixtok-box")#box(width: 200pt, height: 30pt, stroke: 0.5pt)[BOX]],
  [#mark("mixtok-ok")OK],
)
// Auto-width box paired with hyphenated text inside styled wrappers never inflates floor.
#table(
  columns: (auto, auto, 1fr), align: left, inset: zero,
  text(size: 12pt)[#box[1] #("foo-" * 30)],
  [#mark("stbox0-box")#box(width: 200pt, height: 15pt, stroke: 1pt)[BOX]],
  [],
)
#table(
  columns: (auto, auto, 1fr), align: left,
  text(size: 12pt)[#text(style: "italic")[#box[1] #("foo-" * 30)]],
  [#mark("stbox1-box")#box(width: 200pt, height: 15pt, stroke: 1pt)[BOX]],
  [#mark("stbox1-ok")OK],
)
// Auto-sized block/rect/box insets add to inner width; explicit width: auto and
// adjacent blocks split their structural children without inflating col 1.
#table(
  columns: (auto, 1fr), align: left, inset: zero,
  block(inset: 35pt, box(width: 260pt, height: 32pt, stroke: 0.5pt)[#mark("blkin-x")X]),
  [#mark("blkin-c2")#lorem(20)],
)
#table(
  columns: (auto, 1fr), align: left, inset: zero,
  rect(inset: 35pt, box(width: 260pt, height: 32pt, stroke: 0.5pt)[#mark("rectin-x")X]),
  [#mark("rectin-c2")#lorem(20)],
)
#table(
  columns: (auto, auto, 1fr), align: left, inset: zero,
  block(width: auto)[#box[1] #("foo-" * 30)],
  [#mark("blkauto-box")#box(width: 200pt, height: 15pt, stroke: 0.5pt)[BOX]],
  [#mark("blkauto-ok")OK],
)
#table(
  columns: (auto, auto, 1fr), align: left, inset: zero,
  rect(width: auto)[#box[1] #("foo-" * 30)],
  [#mark("rctauto-box")#box(width: 200pt, height: 15pt, stroke: 0.5pt)[BOX]],
  [#mark("rctauto-ok")OK],
)
#table(
  columns: (auto, auto, 1fr), align: left, inset: zero,
  [#block[#box[1] #("foo-" * 30)]#block[#box[2] Next]],
  [#mark("adjblk-box")#box(width: 200pt, height: 15pt, stroke: 0.5pt)[BOX]],
  [#mark("adjblk-ok")OK],
)
// Table inset dictionaries (relative lengths), partial cell overrides, and callbacks.
#table(
  columns: (auto, 1fr), align: left, inset: (x: 35pt),
  table.cell(inset: (y: 2pt))[
    #box(width: 260pt, height: 36pt, stroke: 0.5pt)[#mark("tinh-x")S] Text
  ],
  table.cell(inset: zero)[#mark("tinh-c2")#lorem(20)],
)
#table(
  columns: (auto, 1fr), align: left, inset: (x, y) => (x: 35pt),
  table.cell(inset: (y: 2pt))[
    #box(width: 260pt, height: 36pt, stroke: 0.5pt)[#mark("tcb-x")S] Text
  ],
  table.cell(inset: zero)[#mark("tcb-c2")#lorem(20)],
)
#table(
  columns: (auto, 1fr), align: left, inset: (x: 35pt),
  table.cell[#box(width: 260pt, height: 36pt, stroke: 0.5pt)[#mark("tdef-x")S] Text],
  table.cell(inset: zero)[#mark("tdef-c2")#lorem(20)],
)
// Relative 50% inset/pad (explicit, styled, and inherited set rules) never panics.
#table(columns: (auto, 1fr), align: left, block(inset: 50%, box(width: 150pt)[X]), [#lorem(20)])
#table(columns: (auto, 1fr), align: left, rect(inset: 50%, box(width: 150pt)[X]), [#lorem(20)])
#table(columns: (auto, 1fr), align: left, pad(x: 50%, box(width: 150pt)[X]), [#lorem(20)])
#table(columns: (auto, 1fr), align: left, box(inset: 50%, box(width: 150pt)[X]), [#lorem(20)])
#table(columns: (auto, 1fr), text(style: "italic", pad(x: 50%)[X]), [Second])
#table(columns: (auto, 1fr), text(style: "italic", block(inset: 50%)[X]), [Second])
#table(columns: (auto, 1fr), text(style: "italic", rect(inset: 50%)[X]), [Second])
#table(columns: (auto, 1fr), text(style: "italic", box(inset: 50%)[X]), [Second])
#table(
  columns: (auto, 1fr), align: left,
  [#set block(inset: 50%)
    #block(box(width: 150pt)[X])], [#lorem(20)],
)
#table(
  columns: (auto, 1fr), align: left,
  [#set rect(inset: 50%)
    #rect(box(width: 150pt)[X])], [#lorem(20)],
)
#table(
  columns: (auto, 1fr), align: left,
  [#set pad(x: 50%)
    #pad(box(width: 150pt)[X])], [#lorem(20)],
)
#table(
  columns: (auto, 1fr), align: left,
  [#set box(inset: 50%)
    #box(box(width: 150pt)[X])], [#lorem(20)],
)
// Merged ambient + partial inset overrides and user show-text 50% wrappers never panic.
#table(
  columns: (auto, 1fr), align: left,
  [#set block(inset: (x: 50%))
    #block(inset: (y: 10pt), box(width: 150pt)[X])], [#lorem(20)],
)
#table(
  columns: (auto, 1fr), align: left,
  [#set block(inset: (left: 50%))
    #block(inset: (right: 50%), box(width: 150pt)[X])], [#lorem(20)],
)
#table(
  columns: (auto, 1fr), align: left,
  [#set rect(inset: 50%)
    #rect(inset: (left: 10pt), box(width: 150pt)[X])], [#lorem(20)],
)
#table(
  columns: (auto, 1fr), align: left,
  [#set box(inset: 50%)
    #box(inset: (left: 10pt), box(width: 150pt)[X])], [#lorem(20)],
)
#table(
  columns: (auto, 1fr), align: left,
  [#show text: pad.with(x: 50%)
    X], [#lorem(20)],
)
#table(
  columns: (auto, 1fr), align: left,
  [#show text: it => box(inset: 50%, it)
    X], [#lorem(20)],
)
#table(
  columns: (auto, 1fr), align: left,
  [#show text: pad.with(x: 50%)
    #text(style: "italic")[X]], [#lorem(20)],
)
// Non-singular 20% horizontal padding/inset around a 210pt box preserves its 350pt width.
#table(
  columns: (auto, 1fr), align: left, inset: zero,
  pad(x: 20%, box(width: 210pt, height: 22pt, stroke: 0.5pt)[#mark("p20-x")S]),
  [#mark("p20-c2")#lorem(20)], [#("W" * 30)], [OK],
)
#table(
  columns: (auto, 1fr), align: left, inset: zero,
  block(inset: 20%, box(width: 210pt, height: 22pt, stroke: 0.5pt)[#mark("b20-x")S]),
  [#mark("b20-c2")#lorem(20)], [#("W" * 30)], [OK],
)
#table(
  columns: (auto, 1fr), align: left, inset: zero,
  rect(inset: 20%, box(width: 210pt, height: 22pt, stroke: 0.5pt)[#mark("r20-x")S]),
  [#mark("r20-c2")#lorem(20)], [#("W" * 30)], [OK],
)
#table(
  columns: (auto, 1fr), align: left, inset: zero,
  box(inset: 20%, box(width: 210pt, height: 22pt, stroke: 0.5pt)[#mark("x20-x")S]),
  [#mark("x20-c2")#lorem(20)], [#("W" * 30)], [OK],
)
// Explicit cell placement and nested inner tables never call outer inset callbacks out of bounds.
#table(columns: (auto, 1fr), inset: (x, y) => (1pt,).at(y), table.cell(x: 1)[A], [B])
#table(
  columns: (1fr, 1fr), inset: (x, y) => (1pt, 2pt).at(x),
  [#table(columns: 3, inset: 1pt, [a], [b], [c])], [B],
)
#table(
  columns: (1fr, 1fr), inset: (x, y) => (1pt,).at(y),
  [#table(columns: 1, inset: 1pt, [a], [b])], [B],
)
// Partial table.header and partial body before table.footer start the next group on a new row.
#table(
  columns: (auto, 1fr), inset: zero, align: left,
  table.header(table.cell(x: 0)[A]),
  box(width: 300pt, height: 24pt, stroke: 0.5pt)[#mark("phdr-x")X], [#mark("phdr-y")Y#lorem(20)],
)
#table(
  columns: (auto, 1fr), inset: zero, align: left,
  table.header([A]),
  box(width: 300pt, height: 24pt, stroke: 0.5pt)[#mark("ahdr-x")X], [#mark("ahdr-y")Y#lorem(20)],
)
#table(
  columns: (auto, 1fr), inset: zero, align: left,
  table.header([A], [B], [C]),
  box(width: 300pt, height: 24pt, stroke: 0.5pt)[#mark("mhdr-x")X], [#mark("mhdr-y")Y#lorem(20)],
)
#table(
  columns: (auto, 1fr), inset: zero, align: left,
  [A],
  table.footer(
    box(width: 300pt, height: 24pt, stroke: 0.5pt)[#mark("pftr-x")X],
    [#mark("pftr-y")Y#lorem(20)],
  ),
)
// Pre-positioned header/footer/body cells at future row y: 1 never skip empty row 0.
#table(
  columns: (auto, 1fr), inset: (x, y) => (1pt, 2pt).at(y),
  table.header(table.cell(y: 1)[H]), [A], [B],
)
#table(
  columns: (auto, 1fr), inset: (x, y) => (1pt, 2pt).at(y),
  table.header(table.cell(x: 1, y: 1)[H]), [A], [B],
)
#table(
  columns: (auto, 1fr), inset: (x, y) => (1pt, 2pt).at(y),
  table.header(table.cell(y: 0)[H]), [A], [B],
)
#table(
  columns: (auto, 1fr), inset: (x, y) => (1pt, 2pt).at(y),
  table.footer(table.cell(y: 1)[H]), [A], [B],
)
#table(
  columns: (auto, 1fr), inset: (x, y) => (1pt, 2pt).at(y),
  [A], [B], table.footer(table.cell(y: 1)[H]),
)
#table(
  columns: (auto, 1fr), inset: (x, y) => (1pt, 2pt).at(y),
  table.cell(y: 1)[A], table.header([H]),
)
#table(
  columns: (auto, 1fr), inset: (x, y) => (1pt, 2pt).at(y),
  table.cell(x: 1, y: 1)[A], table.header([H]),
)
#table(
  columns: (auto, 1fr), inset: (x, y) => (1pt, 2pt).at(y),
  [A], table.footer([H]),
)
// Mid-body automatic/explicit/multi-row/rowspan headers advance the shared cursor cleanly.
#table(
  columns: (auto, 1fr), align: left, inset: zero,
  [A], table.header([H]),
  box(width: 300pt, height: 24pt, stroke: 0.5pt)[#mark("hauto-x")X], [#mark("hauto-y")Y#lorem(20)],
)
#table(
  columns: (auto, 1fr), align: left, inset: zero,
  [A], table.header(table.cell(x: 0)[H]), [B],
  box(width: 300pt, height: 24pt, stroke: 0.5pt)[#mark("hx-x")X], [#mark("hx-y")Y#lorem(20)],
)
#table(
  columns: (auto, 1fr), align: left, inset: zero,
  [A], table.header([H], [I], [J]),
  box(width: 300pt, height: 24pt, stroke: 0.5pt)[#mark("hmult-x")X], [#mark("hmult-y")Y#lorem(20)],
)
#table(
  columns: (auto, 1fr), align: left, inset: zero,
  [A], table.header(table.cell(rowspan: 2)[H]),
  box(width: 300pt, height: 24pt, stroke: 0.5pt)[#mark("hrows-x")X], [#mark("hrows-y")Y#lorem(20)],
)
// Contiguous [min..max] header reservation and empty/hline-only headers reserve full rows.
#table(
  columns: (auto, 1fr), align: left,
  inset: (x, y) => if x == 0 and y == 3 { (x: 35pt) } else { zero },
  table.header(table.cell(y: 0)[H], table.cell(y: 2)[J]),
  [#box(width: 260pt, height: 24pt, stroke: 0.5pt)[#mark("fgap-x")X] Some words],
  [#mark("fgap-y")Y#lorem(20)],
)
#table(
  columns: (auto, 1fr), align: left,
  inset: (x, y) => if x == 0 and y == 1 { (x: 35pt) } else { zero },
  table.header(),
  [#box(width: 260pt, height: 24pt, stroke: 0.5pt)[#mark("emp-x")X] Some words],
  [#mark("emp-y")Y#lorem(20)],
)
#table(
  columns: (auto, 1fr), align: left,
  inset: (x, y) => if x == 0 and y == 1 { (x: 35pt) } else { zero },
  table.header(table.hline()),
  [#box(width: 260pt, height: 24pt, stroke: 0.5pt)[#mark("hlh-x")X] Some words],
  [#mark("hlh-y")Y#lorem(20)],
)
// Explicit x-only cell after a mid-body header searches from row 0 without skipping row 0.
#table(
  columns: (auto, 1fr), inset: (x, y) => (1pt, 2pt, 3pt).at(y),
  [A], table.header([H]), table.cell(x: 1)[B], [C], [D],
)
#table(
  columns: (auto, 1fr), inset: (x, y) => (1pt, 2pt, 3pt).at(y),
  [A], table.header([H]), table.cell(x: 1, y: 0)[B], [C], [D],
)
// Body rowspan backfilling row 0 never overwrites an existing header row owner on row 1.
#table(
  columns: (auto, auto, 1fr), align: left, inset: zero,
  [A], table.header([H]), table.cell(x: 1, rowspan: 2)[R],
  box(width: 300pt, height: 24pt, stroke: 0.5pt)[#mark("rspan-x")X], [#mark("rspan-y")Y],
  [#lorem(20)],
)
#table(
  columns: (auto, auto, 1fr), align: left, inset: zero,
  [A], table.header([H]), table.cell(x: 1)[R],
  box(width: 300pt, height: 24pt, stroke: 0.5pt)[#mark("rctrl-x")X], [#mark("rctrl-y")Y],
  [#lorem(20)],
)
// Fixed-width grids (including auto text tracks and explicit cell coordinates) and
// horizontal stacks with explicit spacers never cap auto columns below their width.
#table(
  columns: (auto, 1fr), align: left,
  grid(columns: (300pt,), stroke: 0.5pt, [#mark("grid-start")BOX]), [#mark("grid-col2")#lorem(25)],
  [#("W" * 25)#mark("grid-w-end")], [#mark("grid-ok")ok],
)
#table(
  columns: (auto, 1fr), align: left,
  grid(columns: (200pt, auto), [A], [WWWWWWWWWW#mark("gtext-end")]),
  [#mark("gtext-col2")#lorem(20)],
  [#("W" * 30)], [ok],
)
#table(
  columns: (auto, 1fr), align: left,
  grid(
    columns: 2, grid.cell(x: 0, y: 1)[#box(width: 150pt)[Y]],
    [B], box(width: 150pt)[#align(right)[X#mark("gpos-end")]],
  ),
  [#mark("gpos-col2")#lorem(20)],
  [#("W" * 30)], [ok],
)
#table(
  columns: (auto, 1fr), align: left,
  stack(
    dir: ltr, box(width: 140pt)[X], 30pt,
    box(width: 140pt)[#align(right)[X#mark("stack-end")]],
  ),
  [#mark("stack-col2")#lorem(20)],
  [#("W" * 30)], [ok],
)
// Adjacent styled fragments forming one unbreakable run wrap cleanly without overlap.
#table(
  columns: (1fr, 1fr), align: left,
  [#mark("split-top")#("W" * 15)#strong[#("W" * 15)#mark("split-end")]],
  [#mark("split-right")RIGHT],
)
// Overlong first/middle hyphen and slash runs wrap cleanly without overlapping col 2.
#table(
  columns: (1fr, 1fr),
  [#("W" * 45 + "-end")#mark("hyph-end")], [#mark("hyph-right-start")RIGHT#mark("hyph-right-end")],
)
#table(
  columns: (1fr, 1fr),
  [#("W" * 25 + "/abc")#mark("slash-tok-end")], [#mark("slash-col2")#lorem(20)],
)
// Mixed auto + fr tracks (including weighted 10fr and multi-col auto spans) stay in bounds.
#table(
  columns: (auto, 1fr), align: left,
  [#lorem(50)], [#mark("mix1-start")#("W" * 18)#mark("mix1-end")],
)
#table(
  columns: (auto, 10fr), align: left,
  [#("W" * 17)], [#("W" * 30)#mark("mix10-end")],
)
#table(
  columns: (auto, auto, 1fr), align: left,
  table.cell(colspan: 2)[#lorem(30)], [#mark("mixspan-start")#("W" * 18)#mark("mixspan-end")],
)
#table(
  columns: (auto, 1fr, 1fr), align: left,
  [#lorem(50)], table.cell(colspan: 2)[#mark("mix2-start")#("W" * 26)#mark("mix2-end")],
)
#table(columns: (auto, 1fr), [#("W" * 50)#mark("mix3-c1")], [#mark("mix3-c2")NEXT])
#table(columns: (auto, 1fr), [#lorem(20)], [#mark("mix4-c2")NEXT2#mark("mix4-end")])
// Unbreakable col 1 + wrapping col 2 in (auto, auto) and omitted columns.
#table(
  columns: 2, table.header[Token][Notes],
  [#mark("m1-c1-start")#("W" * 50)#mark("m1-c1-end")], [#mark("m1-c2-start")#lorem(40)],
)
#table([#mark("omit-start")#("W" * 60)#mark("omit-end")])
// Colspan >= 2 starting at col >= 1, rowspan, inline raw, and labeled cell wrapper.
#table(
  columns: 3,
  table.cell(rowspan: 2)[Row], table.cell(colspan: 2)[Spanned#mark("span-end")],
  [A], [B],
)
#table(columns: 3, column-gutter: (4pt,), [X], table.cell(colspan: 2)[Short gutter])
#table(columns: 2, [#raw("abc")], [A *Test* <cell-label> B])
#table(columns: 2, [#raw("W" * 60)#mark("raw-end")], [X])
// CJK wraps natively at full font size; "1/"*100 and NBSP wrap in bounds.
#table(
  columns: 2, table.header[CJK][Tag],
  [#mark("cjk-top")#context metadata((cjk-size: text.size.pt()))#("汉字" * 80)#mark("cjk-end")],
  [X#mark("cjk-x")],
)
#table(columns: 2, [#("1/" * 100)#mark("slash-end")], [X#mark("slash-x")])
#table(columns: 2, [#("abc\u{00a0}" * 60)#mark("nbsp-end")], [X#mark("nbsp-x")])
// Default alignment is left for col 0 and right for later cols; explicit align overrides it.
#table(columns: (1fr, 1fr), table.header[Metric][Notes], [Alpha], [x#mark("default-col2")])
#table(
  columns: (1fr, 1fr), align: (left, left), table.header[Metric][Notes],
  [Alpha], [x#mark("left-col2")],
)
#[
  #set table(align: left)
  #table(columns: (1fr, 1fr), table.header[Metric][Notes], [Alpha], [x#mark("set-left-col2")])
]
// 120-row multi-page table with unbreakable tokens and footer paginates natively.
#figure(
  table(
    columns: (auto, 1fr), table.header[Row][Token],
    ..range(120).map(i => ([#metadata((mp-row: i))#i], [#("W" * 54)])).flatten(),
    table.footer[End][120 rows],
  ),
  caption: [Multi-page table with long tokens.#mark("mp-cap")],
)
#context {
  let at(name) = locate(label(name)).position()
  for prefix in ("wrap", "figure") {
    let height = at(prefix + "-bottom").y - at(prefix + "-top").y
    assert(height > 40pt, message: prefix + " table was shrunk: " + repr(height))
  }
  let left-edge = page.margin.left
  let right-edge = page.width - page.margin.right
  for name in (
    "wrap-right", "wide-left", "wide-right", "short-gutter-right", "full-gutter-right",
    "em-right", "ny-mix-end", "ny-narrow-end", "phrase-end", "ny-join-end", "link-join-end",
    "large-end", "split-end", "grid-w-end", "hyph-end", "hyph-right-end", "slash-tok-end",
    "mix1-start", "mix1-end", "mix10-end", "mixspan-start", "mixspan-end",
    "mix2-start", "mix2-end", "mix3-c1", "mix4-end", "m1-c1-start", "m1-c1-end",
    "omit-start", "omit-end", "span-end", "raw-end", "cjk-end", "cjk-x",
    "slash-end", "slash-x", "nbsp-end", "nbsp-x",
  ) {
    let x = at(name).x
    assert(x >= left-edge - 0.5pt, message: name + " overflows left margin: " + repr(x))
    assert(x <= right-edge + 0.5pt, message: name + " overflows right margin: " + repr(x))
  }
  // Short column-gutter array (30pt,) scales identically to explicit (30pt, 30pt).
  assert(
    calc.abs((at("short-gutter-right").x - at("full-gutter-right").x).pt()) < 0.5,
    message: "short column-gutter differed from repeated gutter",
  )
  // User text show rules remained active in plain, narrow, mixed, and multi-word cells.
  let ny-hits = query(metadata)
    .filter(m => type(m.value) == dictionary and m.value.at("ny-replaced", default: false))
  assert.eq(ny-hits.len(), 4, message: "user text show rule broken inside table")
  assert(at("ny-join-end").x < at("ny-join-right").x, message: "ny-join overlapped RIGHT")
  assert(at("link-join-end").x < at("link-join-right").x, message: "link-join overlapped RIGHT")
  let phrase-hits = query(metadata)
    .filter(m => type(m.value) == dictionary and m.value.at("phrase-replaced", default: false))
  assert.eq(phrase-hits.len(), 1, message: "multi-word show rule broken inside mixed cell")
  assert(at("large-end").x < at("large-right").x, message: "20pt token overlapped RIGHT")
  assert(at("large-end").y > at("large-top").y + 10pt, message: "20pt token did not wrap")
  assert(
    at("box-col2").x >= at("box-start").x + 300pt,
    message: "auto column capped below fixed 300pt box",
  )
  assert(
    at("inset-col2").x >= at("inset-inner").x + 300pt,
    message: "auto column ignored outer box inset around inner 270pt box",
  )
  assert(
    at("em-box-col2").x >= at("em-box-start").x + 300pt,
    message: "styled 20pt 15em box resolved at outer font size",
  )
  assert(
    at("mixst-ok").x >= at("mixst-box").x + 200pt,
    message: "styled square + bold words squeezed col 2 fixed box",
  )
  assert(
    at("mixtok-ok").x >= at("mixtok-box").x + 200pt,
    message: "styled square + long token squeezed col 2 fixed box",
  )
  assert(
    at("stbox0-box").x + 200pt <= right-edge + 0.5pt,
    message: "styled box + hyphen text pushed col 2 box past right margin",
  )
  assert(
    at("stbox1-ok").x >= at("stbox1-box").x + 200pt and at("stbox1-ok").x <= right-edge + 0.5pt,
    message: "nested styled box + hyphen text overlapped col 3 or right margin",
  )
  assert(
    at("blkin-c2").x >= at("blkin-x").x + 295pt,
    message: "block(inset: 35pt) lost horizontal inset in auto floor",
  )
  assert(
    at("rectin-c2").x >= at("rectin-x").x + 295pt,
    message: "rect(inset: 35pt) lost horizontal inset in auto floor",
  )
  for prefix in ("blkauto", "rctauto", "adjblk") {
    assert(
      at(prefix + "-ok").x >= at(prefix + "-box").x + 200pt - 0.5pt
        and at(prefix + "-box").x + 200pt <= right-edge + 0.5pt,
      message: prefix + " squeezed col 2 box or pushed it past right margin",
    )
  }
  for prefix in ("tinh", "tcb", "tdef") {
    assert(
      at(prefix + "-c2").x >= at(prefix + "-x").x + 295pt - 0.5pt,
      message: prefix + " table horizontal inset was ignored or lost on partial cell inset",
    )
  }
  for prefix in ("p20", "b20", "r20", "x20") {
    assert(
      at(prefix + "-c2").x >= at(prefix + "-x").x + 280pt - 0.5pt,
      message: prefix + " 20% horizontal padding/inset was discarded in auto floor",
    )
  }
  for prefix in (
    "phdr", "ahdr", "mhdr", "pftr", "hauto", "hx", "hmult", "hrows", "rspan", "rctrl",
  ) {
    assert(
      at(prefix + "-y").x >= at(prefix + "-x").x + 300pt - 0.5pt
        and calc.abs((at(prefix + "-y").y - at(prefix + "-x").y).pt()) < 1,
      message: prefix + " partial/mid-body header/footer shifted col 0 box into col 1",
    )
  }
  for prefix in ("fgap", "emp", "hlh") {
    assert(
      at(prefix + "-y").x >= at(prefix + "-x").x + 295pt - 0.5pt
        and calc.abs((at(prefix + "-y").y - at(prefix + "-x").y).pt()) < 1,
      message: prefix + " gap/empty/hline header shifted body inset row",
    )
  }
  assert(
    at("grid-col2").x >= at("grid-start").x + 300pt,
    message: "auto column capped below fixed 300pt grid",
  )
  assert(at("grid-w-end").x < at("grid-ok").x, message: "grid row 2 token overlapped col 2")
  assert(at("gtext-end").x < at("gtext-col2").x, message: "grid (200pt, auto) overlapped col 2")
  assert(at("gpos-end").x < at("gpos-col2").x, message: "placed grid.cell overlapped col 2")
  assert(at("stack-end").x < at("stack-col2").x, message: "ltr stack with spacer overlapped col 2")
  assert(at("split-end").x < at("split-right").x, message: "joined styled run overlapped RIGHT")
  assert(at("split-end").y > at("split-top").y + 10pt, message: "joined styled run did not wrap")
  // First/intermediate wrapped lines stay left of col 2 (verify multi-line break occurred).
  assert(at("hyph-end").y > at("hyph-right-start").y + 20pt, message: "W*45-end did not wrap")
  assert(at("hyph-end").x < at("hyph-right-start").x, message: "W*45-end overlapped RIGHT")
  assert(at("slash-tok-end").y > at("slash-col2").y + 10pt, message: "W*25/abc did not wrap")
  assert(at("mix3-c1").x < at("mix3-c2").x, message: "(auto, 1fr) col 1 overlapped NEXT")
  assert(at("mix1-start").x < right-edge - 80pt, message: "(auto, 1fr) clipped fr column")
  assert(at("mixspan-start").x < right-edge - 80pt, message: "(auto, auto, 1fr) clipped fr")
  assert(at("mix2-start").x < right-edge - 120pt, message: "(auto, 1fr, 1fr) clipped span")
  assert(at("m1-c1-end").x < at("m1-c2-start").x, message: "col 1 overlapped col 2")
  let cjk-size = query(metadata)
    .find(m => type(m.value) == dictionary and "cjk-size" in m.value).value.cjk-size
  assert(calc.abs(cjk-size - label-size.pt()) < 0.1, message: "CJK shrunk: " + repr(cjk-size))
  assert(
    at("cjk-end").page > at("cjk-top").page or at("cjk-end").y > at("cjk-top").y + 20pt,
    message: "CJK cell did not wrap",
  )
  assert(at("left-col2").x + 100pt < at("default-col2").x, message: "explicit align failed")
  assert(
    calc.abs((at("set-left-col2").x - at("left-col2").x).pt()) < 0.5,
    message: "set table(align: left) failed",
  )
  let rows = query(metadata)
    .filter(m => type(m.value) == dictionary and "mp-row" in m.value)
    .map(m => (r: m.value.mp-row, p: m.location().page(), y: m.location().position().y))
  assert.eq(rows.len(), 120, message: "missing multi-page table rows")
  assert.eq(at("mp-cap").page, rows.first().p, message: "caption orphaned from first row")
  assert(rows.last().p > rows.first().p, message: "120-row table did not break across pages")
  for i in range(1, rows.len()) {
    let prev = rows.at(i - 1)
    let curr = rows.at(i)
    assert(
      curr.p > prev.p or (curr.p == prev.p and curr.y > prev.y + 1pt),
      message: "multi-page table rows overlapped at row " + str(i),
    )
  }
}
