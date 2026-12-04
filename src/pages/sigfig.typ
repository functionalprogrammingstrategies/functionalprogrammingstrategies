// A small library for drawing signal dependency graphs in the book's style.
// Every state is distinguished by line style as well as colour, so the
// figures work in black and white printing.
#import "@preview/fletcher:0.5.8" as fletcher: diagram, node, edge
#import "stdlib.typ": target, palette

// Typst's HTML export can't lay out a diagram directly, so in HTML we render
// it to an inline SVG with html.frame. Wrap every figure body in this.
#let frame(body) = context {
  if target() == "html" { html.frame(body) } else { body }
}

#let ink = rgb("#333333")
#let accent = palette.accent
#let tint = palette.mint
#let faint = rgb("#BBBBBB")

// Node states:
//  clean    — cached value is up to date
//  dirty    — marked as possibly out of date (dashed outline)
//  computed — (re)computed in this step (thick accent outline, tinted)
//  changed  — a source whose value was just set (thick accent outline)
//  unused   — not involved in this step (faint)
#let node-style(state) = {
  if state == "clean" {
    (fill: white, stroke: 0.8pt + ink)
  } else if state == "dirty" {
    (fill: white, stroke: (paint: accent, thickness: 1pt, dash: "dashed"))
  } else if state == "computed" {
    (fill: tint, stroke: 1.8pt + accent)
  } else if state == "changed" {
    (fill: tint, stroke: 1.8pt + accent)
  } else if state == "unused" {
    (fill: white, stroke: 0.6pt + faint)
  } else {
    panic("unknown state: " + state)
  }
}

// The width of a signal's node: the side of a square, the diameter of a circle
#let sig-size = 2.2em

// A signal. Sources are drawn as squares, derived signals as circles.
// The node is named after the signal, so edges can refer to it by name. Pass
// id when the same signal appears more than once in a diagram.
#let sig(pos, name, state: "clean", source: false, id: none) = {
  let style = node-style(state)
  let body = text(
    fill: if state == "unused" { faint } else { ink },
    raw(name),
  )
  node(
    pos,
    body,
    name: label(if id == none { name } else { id }),
    ..if source {
      (shape: rect, width: sig-size, height: sig-size)
    } else {
      // Fletcher circumscribes a circle around a given width and height, so
      // give the radius instead to make the circle sig-size across.
      (shape: circle, radius: sig-size / 2)
    },
    ..style,
  )
}

// A dependency, drawn in the direction data flows (upstream to downstream).
// kind: "plain", "push" (invalidation or recomputation travelling down),
// "pull" (a demand travelling up), or "unused". note is an optional label
// drawn beside the edge, on note-side (left or right, looking along the edge).
#let dep(from, to, kind: "plain", bend: 0deg, note: none, note-side: auto) = {
  let note-args = if note == none { (:) } else {
    (label: text(size: 8pt, note), label-sep: 0.3em, label-side: note-side)
  }
  if kind == "plain" {
    edge(label(from), label(to), "-|>", stroke: 0.7pt + ink, bend: bend, ..note-args)
  } else if kind == "push" {
    edge(label(from), label(to), "-|>", stroke: 1.4pt + accent, bend: bend, ..note-args)
  } else if kind == "pull" {
    // Drawn against the data flow, from the reader back to what it reads
    edge(
      label(to),
      label(from),
      "-|>",
      stroke: (paint: accent, thickness: 1.2pt, dash: "dotted"),
      bend: bend,
      ..note-args,
    )
  } else if kind == "unused" {
    edge(label(from), label(to), "-|>", stroke: 0.6pt + faint, bend: bend, ..note-args)
  }
}

// A captioned panel, for sequences of diagrams.
#let panel(caption, body) = box(width: 100%)[
  #align(center, body)
  #v(0.4em)
  #align(center, text(size: 9pt, caption))
]

#let legend(..entries) = {
  set text(size: 8pt)
  grid(
    columns: entries.pos().len() * 2,
    column-gutter: 0.5em,
    align: horizon,
    ..entries
      .pos()
      .map(((state, desc)) => (
        box(
          width: 1em,
          height: 1em,
          radius: 50%,
          ..node-style(state),
        ),
        box(inset: (right: 1em), desc),
      ))
      .flatten()
  )
}
