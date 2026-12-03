// Figures for the monads chapter. Each is a value to use as the body of a
// #figure, e.g.
//
//   #figure(figures.hierarchy, caption: [...])
#import "../sigfig.typ": frame, ink, diagram, node, edge
#import "../stdlib.typ": fonts, palette

// A type class, showing its name and characteristic method
#let type-class(pos, name, method) = node(
  pos,
  {
    text(font: fonts.heading, size: 10pt, name)
    if method != none {
      linebreak()
      text(size: 8pt, raw(method))
    }
  },
  name: label(name),
  shape: rect,
  width: 7.5em,
  height: 3.2em,
  stroke: 0.8pt + ink,
  fill: white,
)

// An arrow from a type class to a type class it extends
#let extends(sub, super) = edge(
  label(sub),
  label(super),
  "-|>",
  stroke: 0.8pt + palette.accent,
)

// The hierarchy of sequencing type classes
#let hierarchy = frame(diagram(
  spacing: (1.5em, 2em),
  type-class((0, 0), "Semigroupal", "product"),
  type-class((1, 0), "Functor", "map"),
  type-class((0.5, 1), "Apply", "ap"),
  type-class((0, 2), "Applicative", "pure"),
  type-class((1, 2), "FlatMap", "flatMap"),
  type-class((0.5, 3), "Monad", none),
  extends("Apply", "Semigroupal"),
  extends("Apply", "Functor"),
  extends("Applicative", "Apply"),
  extends("FlatMap", "Apply"),
  extends("Monad", "Applicative"),
  extends("Monad", "FlatMap"),
))
