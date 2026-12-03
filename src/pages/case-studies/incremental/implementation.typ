#import "figures.typ"
== Implementing Caching

In the previous section we implemented a very basic approach to incremental computing,
and saw that we could make it much more efficient by implementing caching.
In this section we'll do just that, moving through three different implementations:
we'll start with caching in the pull-based model, then switch to push-based evaluation,
before finally combining the two in a push-pull model that gives the best of both worlds.


=== Lazy Caching

Our starting point is the pull-based implementation from the previous section.
To add caching we could add a mutable value to every `Signal`,
like already exists in `State`.

```scala mdoc:silent
import scala.compiletime.uninitialized

trait Signal[A]:
  self =>

  private var current: A = uninitialized

  def get: A =
    current
```

As we saw in the previous section,
so long as this state is unobservable---that is to say, so long as this implementation is *observationally equivalent* to the baseline implementation---then we are fine.

Our first issue is making sure `current` is initialized before `get` returns.
Where does the initial value for `current` come from?
We could ask the user to pass it in, say as a constructor parameter.

```scala mdoc:silent:reset
trait Signal[A](initialValue: A):
  self =>

  private var current: A = initialValue

  def get: A =
    current
```

This changes the order of evaluation.
The baseline system is lazy, and only computes when `get` is called.
This implementation is eager, and computes when the `Signal` is constructed.
However we need some kind of effect to tell the difference,
and we don't currently support effects so observational equivalence holds.

We still have a problem: we never update our cache.
If a source changes all the downstream values are invalid.
We can change `get` so it recomputes before it returns.
Let's name the method that does the recomputation `refresh`.
Then we could sketch an implementation like

```scala mdoc:silent:reset
trait Signal[A]:
  self =>

  /** Bring this signal up to date, setting current.
    */
  protected def refresh(): Long

  /** The value as of the most recent refresh. */
  protected def current: A

  def get: A =
    refresh()
    current
```

We have restored the lazy semantics, and we have cached the current value.
Unfortunately our cache does nothing, as every call to `get` refreshes it.
What this shows is the problem to solve is invalidation, not caching per se.
In other words, the real problem to solve is determining when the cache is invalid,
as recomputing the cache is trivial.

To solve the invalidation problem we need to think about the situations that invalidate a cache, and the information that is available in the current, pull-based, model.

It seems fairly obvious when the cache is invalid: when an upstream value has changed.

#figure(
  figures.stale-cache,
  caption: [After `a.set(5)` the cached values of `c`, `d`, and `e` are out of date. `b` is not affected.],
) <fig:incremental:stale-cache>

However, remember that, unlike streams, we can have multiple sinks. If the user calls `get` on a sink that shares an upstream node with our node, that call to `get` will update the upstream node. This means we don't need to traverse all the way to sources to update: we can stop at the first up-to-date node we find. (Badly written. An example would really help.)

#figure(
  figures.shared-upstream,
  caption: [`d` and `e` share `c`. Once `d.get` has brought `c` up to date, `e.get` can stop at `c`.],
) <fig:incremental:shared-upstream>
