#import "../../stdlib.typ": href, narrative-cite
== Conclusions
<sec:case-study:incremental:conclusions>

#href("https://github.com/tc39/proposal-signals")[TC39 JavaScript Signals standard proposal]

/*
Notes for writing this section.

Releasing signals (promised in @sec:case-study:incremental:dynamic, "What's
Left"). Our implementation releases a signal when its last listener
unsubscribes, so signals created inside flatMap are released when flatMap
switches away from them. A signal that only the user reads never has a listener,
so it is never released: its upstream signals refer to it, so it can't be
garbage collected, and every upstream change invalidates it. Approaches in real
systems:

- Weak references. Upstream signals hold listeners through weak references
  (JVM WeakReference, JS WeakRef / FinalizationRegistry), so the garbage
  collector can break the link once nothing else refers to the signal.
  Downsides: release happens at an unpredictable time, and until then the
  signal is still invalidated.

- Explicit disposal. The user calls dispose, or signals are created inside an
  owner scope that disposes everything created in it when the scope ends or
  recomputes (SolidJS owners / createRoot). Predictable, but manual, and it is
  possible to use a signal after disposing it.

- Observed vs unobserved. Only signals with an observer are connected to the
  graph; the rest are computed on demand without subscribing. Jane Street's
  Incremental calls connected nodes "necessary", and observers must be
  explicitly disabled. The TC39 proposal does something similar with watched /
  unwatched computed signals. CHECK: I believe unwatched computeds there fall
  back to checking upstream version numbers, i.e. our lazy caching, so real
  systems combine lazy caching and push-pull. If so, that's a good point to
  make.

Release interacts with effects (see the effects DECISION in the structure
notes): an effect is the thing that keeps part of the graph live, so it needs
its own disposal.
*/
