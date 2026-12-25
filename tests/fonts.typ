// Built-in `monash-fonts` filters against `--input monash-fonts=...` inventory
// when present, while custom explicit font arguments pass through unchanged.
#import "@preview/unofficial-monash-report:0.2.1": *
#let variant = sys.inputs.at("variant", default: "monash")
#let custom-stack = ("Libertinus Serif", "DejaVu Sans Mono")
#show: if variant == "custom" {
  assignment.with(title: [Fonts], font: custom-stack)
} else {
  assignment.with(..monash-fonts, title: [Fonts])
}
Body text.
#context {
  if variant == "custom" {
    assert.eq(
      text.font, ("libertinus serif", "dejavu sans mono"),
      message: "custom explicit font stack must not be filtered",
    )
  } else {
    let f = if type(text.font) == array { text.font } else { (text.font,) }
    assert(f.len() >= 1, message: "monash-fonts resolved to empty stack")
    assert(
      f.all(name => name in ("stix two text", "libertinus serif")),
      message: "unexpected body font: " + repr(f),
    )
  }
}
