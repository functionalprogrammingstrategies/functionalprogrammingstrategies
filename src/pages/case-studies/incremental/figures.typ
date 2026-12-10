// Figures for the incremental computing case study. Each is a value to use as
// the body of a #figure, e.g.
//
//   #figure(figures.example-graph, caption: [...])
#import "../../sigfig.typ": *
#import "../../stdlib.typ": palette

// The example graph from design.typ: c = a.product(b), d and e map c.
#let example-graph = frame(diagram(
  spacing: (1.6em, 2.4em),
  sig((0, 0), "a", source: true),
  sig((2, 0), "b", source: true),
  sig((1, 1), "c"),
  sig((0, 2), "d"),
  sig((2, 2), "e"),
  dep("a", "c"),
  dep("b", "c"),
  dep("c", "d"),
  dep("c", "e"),
  node((3.4, 0), text(size: 9pt, style: "italic")[upstream], stroke: none),
  edge((3.4, 0.3), (3.4, 1.7), "<|-|>", stroke: 0.6pt + faint),
  node((3.4, 2), text(size: 9pt, style: "italic")[downstream], stroke: none),
))

// The diamond from design.typ: z uses y twice.
#let diamond = frame(diagram(
  spacing: (2em, 3em),
  sig((0, 0), "x", source: true),
  sig((0, 1), "y"),
  sig((0, 2), "z"),
  dep("x", "y"),
  dep("y", "z", bend: 45deg),
  dep("y", "z", bend: -45deg),
))

// What z.get does in the first implementation: the diamond unrolled into a
// tree, with y computed once per use. Upstream is at the top, as in the other
// figures, so the tree hangs upside down from z.
#let naive-get = frame(stack(
  spacing: 1em,
  align(center, diagram(
    spacing: (1.6em, 2.4em),
    sig((0, 0), "x", source: true, id: "x1"),
    sig((2, 0), "x", source: true, id: "x2"),
    sig((0, 1), "y", state: "computed", id: "y1"),
    sig((2, 1), "y", state: "computed", id: "y2"),
    sig((1, 2), "z", state: "computed"),
    dep("y1", "z", kind: "pull"),
    dep("y2", "z", kind: "pull"),
    dep("x1", "y1", kind: "pull"),
    dep("x2", "y2", kind: "pull"),
  )),
  align(center, legend(
    ("computed", [computed]),
    ("clean", [read, no work]),
  )),
))

// Depth-first push on a diamond (eager caching), showing the glitch.
#let eager-glitch = {
  let dia(states, edges, note: none) = stack(
    spacing: 0.6em,
    diagram(
      spacing: (1.4em, 2em),
      ..("a", "b", "c", "d")
        .zip(((1, 0), (0, 1), (2, 1), (1, 2)))
        .map(((name, pos)) => sig(
          pos,
          name,
          source: name == "a",
          state: states.at(name, default: "clean"),
        )),
      ..(("a", "b"), ("a", "c"), ("b", "d"), ("c", "d")).map(((f, t)) => dep(
        f,
        t,
        kind: edges.at(f + t, default: "plain"),
      )),
    ),
    text(size: 8pt, note),
  )

  frame(stack(
    spacing: 1em,
    grid(
      columns: (1fr, 1fr, 1fr),
      column-gutter: 0.5em,
      panel[(1) `a.set(5)` notifies `b`, which recomputes and notifies `d`][
        #dia(
          (a: "changed", b: "computed", d: "computed"),
          (ab: "push", bd: "push"),
          note: [new `b`, *old* `c`: a glitch],
        )
      ],
      panel[(2) then `a` notifies `c`, which recomputes and notifies `d` again][
        #dia(
          (c: "computed", d: "computed"),
          (ac: "push", cd: "push"),
          note: [new `b`, new `c`: correct],
        )
      ],
      panel[(3) Result: `d` was computed twice for one change][
        #dia((:), (:), note: [4 computations, not 3])
      ],
    ),
    align(center, legend(
      ("computed", [set / recomputed]),
      ("clean", [unchanged]),
    )),
  ))
}

// Push-pull: set marks downstream signals dirty, get recomputes only what it
// needs.
#let push-pull = {
  let g(states, edges) = diagram(
    spacing: (1.4em, 2.2em),
    sig((0, 0), "a", source: true, state: states.at("a", default: "clean")),
    sig((2, 0), "b", source: true, state: states.at("b", default: "clean")),
    sig((0, 1), "c", state: states.at("c", default: "clean")),
    sig((2, 1), "g", state: states.at("g", default: "clean")),
    sig((0, 2), "e", state: states.at("e", default: "clean")),
    sig((1, 2), "d", state: states.at("d", default: "clean")),
    ..(("a", "c"), ("b", "g"), ("c", "e"), ("c", "d"), ("g", "d")).map(((
      f,
      t,
    )) => dep(f, t, kind: edges.at(f + t, default: "plain"))),
  )

  frame(stack(
    spacing: 1em,
    grid(
      columns: (1fr, 1fr, 1fr),
      column-gutter: 0.5em,
      panel[(1) Everything is up to date][#g((:), (:))],
      panel[(2) `a.set(10)` pushes invalidation down][
        #g(
          (a: "changed", c: "dirty", e: "dirty", d: "dirty"),
          (ac: "push", ce: "push", cd: "push"),
        )
      ],
      panel[(3) `d.get` pulls, recomputing only what `d` needs][
        #g(
          (c: "computed", d: "computed", e: "dirty"),
          (ac: "pull", cd: "pull", gd: "pull"),
        )
      ],
    ),
    align(center, legend(
      ("changed", [set / recomputed]),
      ("dirty", [dirty]),
      ("clean", [clean]),
    )),
  ))
}

// The example graph with per-signal states and edge kinds, for figures that
// step through what happens to it.
#let example-graph-with(states, edges) = diagram(
  spacing: (1.4em, 2.2em),
  ..("a", "b", "c", "d", "e")
    .zip(((0, 0), (2, 0), (1, 1), (0, 2), (2, 2)))
    .map(((name, pos)) => sig(
      pos,
      name,
      source: name in ("a", "b"),
      state: states.at(name, default: "clean"),
    )),
  ..(("a", "c"), ("b", "c"), ("c", "d"), ("c", "e")).map(((f, t)) => dep(
    f,
    t,
    kind: edges.at(f + t, default: "plain"),
  )),
)

// Lazy caching: changing a source makes every cached value downstream of it
// out of date.
#let stale-cache = frame(stack(
  spacing: 1em,
  align(center, example-graph-with(
    (a: "changed", c: "dirty", d: "dirty", e: "dirty"),
    (:),
  )),
  align(center, legend(
    ("changed", [set]),
    ("dirty", [out of date]),
    ("clean", [up to date]),
  )),
))

// Lazy caching: two sinks share c. The first get recomputes c. The second
// still walks all the way to the sources, as a pull-based node can only find
// out about changes by asking, but it doesn't recompute c.
#let shared-upstream = frame(stack(
  spacing: 1em,
  grid(
    columns: (1fr, 1fr),
    column-gutter: 0.5em,
    panel[(1) `d.get` checks the sources, and recomputes `c` and `d`][
      #example-graph-with(
        (c: "computed", d: "computed", e: "dirty"),
        (ac: "pull", bc: "pull", cd: "pull"),
      )
    ],
    panel[(2) `e.get` checks the sources again, but only recomputes `e`][
      #example-graph-with(
        (e: "computed"),
        (ac: "pull", bc: "pull", ce: "pull"),
      )
    ],
  ),
  align(center, legend(
    ("computed", [recomputed]),
    ("dirty", [out of date]),
    ("clean", [up to date]),
  )),
))

// Eager caching: set pushes the change to everything downstream, so get has
// nothing to do. Compare to shared-upstream.
#let eager-push = frame(stack(
  spacing: 1em,
  grid(
    columns: (1fr, 1fr),
    column-gutter: 0.5em,
    panel[(1) `a.set(5)` recomputes `c`, which in turn recomputes `d` and `e`][
      #example-graph-with(
        (a: "changed", c: "computed", d: "computed", e: "computed"),
        (ac: "push", cd: "push", ce: "push"),
      )
    ],
    panel[(2) `d.get` and `e.get` return cached values, and do no work][
      #example-graph-with((:), (:))
    ],
  ),
  align(center, legend(
    ("computed", [set / recomputed]),
    ("clean", [up to date]),
  )),
))

// Lazy caching with version numbers, after a.set(5) and then d.get. Each node
// is annotated with its version, and each edge with the version of the
// upstream node that the downstream node last saw. e last saw an older version
// of c than c's current one, so e must recompute.
#let versions = {
  let version(pos, n) = node(
    pos,
    text(size: 8pt, style: "italic")[v#n],
    stroke: none,
  )
  let seen(n, stale: false) = if stale {
    text(fill: palette.pink, weight: "bold")[saw v#n]
  } else [saw v#n]

  frame(stack(
    spacing: 1em,
    align(center, diagram(
      spacing: (2.2em, 2.6em),
      sig((0, 0), "a", source: true),
      sig((2, 0), "b", source: true),
      sig((1, 1), "c"),
      sig((0, 2), "d"),
      sig((2, 2), "e", state: "dirty"),
      version((-0.55, 0), 1),
      version((2.55, 0), 0),
      version((1.55, 1), 2),
      version((-0.55, 2), 2),
      version((2.55, 2), 1),
      dep("a", "c", note: seen(1), note-side: right),
      dep("b", "c", note: seen(0), note-side: left),
      dep("c", "d", note: seen(2), note-side: right),
      dep("c", "e", note: seen(1, stale: true), note-side: left),
    )),
    align(center, legend(
      ("dirty", [out of date]),
      ("clean", [up to date]),
    )),
  ))
}

// Dynamic dependencies: view = settingsOpen.flatMap(open => if open then
// settings else main), where settings = layout.map(...). Closing the settings
// moves view's dependency from settings to main. Single letter labels, as the
// full names don't fit in a node; the caption gives the full names.
#let dynamic-switch = {
  let g(states, edges) = diagram(
    spacing: (1.6em, 2.2em),
    sig((0, 0), "o", source: true, state: states.at("o", default: "clean")),
    sig((1, 0), "l", source: true, state: states.at("l", default: "clean")),
    sig((2, 0), "m", source: true, state: states.at("m", default: "clean")),
    sig((1, 1), "s", state: states.at("s", default: "clean")),
    sig((1, 2), "v", state: states.at("v", default: "clean")),
    ..(("o", "v"), ("l", "s"), ("s", "v"), ("m", "v")).map(((f, t)) => dep(
      f,
      t,
      kind: edges.at(f + t, default: "plain"),
    )),
  )

  frame(stack(
    spacing: 1em,
    grid(
      columns: (1fr, 1fr),
      column-gutter: 0.5em,
      panel[(1) The settings are open, so `v` depends on `s`][
        #g((m: "unused"), (mv: "unused"))
      ],
      panel[(2) After `o.set(false)` and `v.get`, `v` depends on `m`][
        #g((s: "unused", l: "unused"), (sv: "unused", ls: "unused"))
      ],
    ),
    align(center, legend(
      ("clean", [in the graph]),
      ("unused", [not a dependency of `v`]),
    )),
  ))
}
