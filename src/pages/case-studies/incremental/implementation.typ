#import "figures.typ"
== Implementing Caching

In the previous section we implemented a very basic approach to incremental computing,
and saw that we could make it much more efficient by implementing caching.
In this section we'll do just that, evolving our implementation through lazy caching, to eager invalidation, and finishing with a push-pull model that gives the best of both worlds.


=== Lazy Caching

Our starting point is the pull-based implementation from the previous section.
To add caching we could add a mutable value to every `Signal`,
like the one `State` already has.

```scala mdoc:silent
import scala.compiletime.uninitialized

trait Signal[A]:
  self =>

  private var current: A = uninitialized

  def get: A =
    current
```

As we saw in the previous section,
so long as this state is unobservable we are fine.
However, it's not clear how we will work with the caches.
How do we initialize them,
and how do we tell when one is invalid and needs to be refreshed?

Let's look at when a cache can become invalid.
The obvious situation is when an upstream value has changed, as shown in @fig:incremental:stale-cache.

#figure(
  figures.stale-cache,
  caption: [After `a.set(5)` the cached values of `c`, `d`, and `e` are out of date. `b` is not affected.],
) <fig:incremental:stale-cache>

In our pull-based model a node only holds references upstream.
This means it cannot be told that an upstream value has changed; it must ask.
Therefore, each call to `get` must do a full traversal of the upstream graph to determine if any source has changed.
Caching cannot save us the graph traversal---this is necessary to look for changes---but it can save on recomputation.

Remember that, unlike streams, we can have multiple sinks.
Consider the situation shown in @fig:incremental:shared-upstream.
We have two sinks, `d` and `e`, that share an intermediate node `c`.
Calling `get` on `d` should update `c`,
so a later call to `e.get` doesn't have to recompute `c` so long as neither of the sources has changed.

#figure(
  figures.shared-upstream,
  caption: [`d` and `e` share `c`. After `d.get`, `e.get` still checks both sources, but only recomputes `e`.],
) <fig:incremental:shared-upstream>

This analysis shows us that we need a cheap way to determine if a node has changed,
but crucially the question we're answering is not "has this node changed?" but "has this node changed since _I_ last looked?"
If two nodes share a dependency that has changed, one might have recomputed with the new value but the other may not have.
This is the situation shown in the first panel of @fig:incremental:shared-upstream.

This suggests each node reports a version number that obeys a simple rule:
if this node's value may have changed, the version number will be different from any previous version number#footnote[
    Why do I say "_may_ have changed"?
    A node may be recomputed, or a source set, to the same value it had before.
    The version number will still change in this case.
    We could avoid this change with an equality check, known as *early cutoff*, but that adds extra complexity while not adding anything essential to the case study.
].
For the version number to be accurate, asking a node for its version number must also bring the node's value up to date (which may cause the version number to change).
This is the traversal we discussed above. We see that checking for changes and updating values are interleaved.

Each node will maintain both its version number and the numbers of its immediate upstream dependencies.
Checking for a change simply involves comparing the remembered version numbers against the actual version numbers the dependencies report.
If there is no difference, no recomputation is needed.
@fig:incremental:versions shows this in action.

Version numbers also allow us to solve the problem of initializing the cache:
if every node starts its own version number at 0 and the numbers of the immediate dependencies at -1, the first access will cause the cache to be initialized.

#figure(
  figures.versions,
  caption: [Version numbers after `a.set(5)` and then `d.get`. Each node is marked with its
version, and each edge with the version of the upstream node that the downstream node last saw.
`e` last saw an older version of `c`, so it must recompute.],
) <fig:incremental:versions>

That's everything we need to implement this version of caching.
My implementation of `Signal` added a method to bring it up to date, and access to the cached value.

```scala mdoc:reset:silent
import scala.compiletime.uninitialized

trait Signal[A]:
  self =>

  /** Bring this signal up to date and return its version. The version
    * changes whenever the value may have changed.
    */
  protected def refresh(): Long

  /** The value as of the most recent refresh. */
  protected def current: A

  def get: A =
    refresh()
    current
```

The `map` and `product` methods are implemented as before, but now the returned signals must maintain the version numbers and implement `refresh`.

```scala
  def map[B](f: A => B): Signal[B] =
    new Signal[B]:
      private var value: B = uninitialized
      private var version: Long = 0
      // Version of upstream the value was computed from. -1 means never.
      private var seen: Long = -1

      protected def refresh(): Long =
        val upstream = self.refresh()
        if upstream != seen then
          value = f(self.current)
          seen = upstream
          version += 1
        version

      protected def current: B = value

  def product[B](that: Signal[B]): Signal[(A, B)] =
    new Signal[(A, B)]:
      private var value: (A, B) = uninitialized
      private var version: Long = 0
      private var seenLeft: Long = -1
      private var seenRight: Long = -1

      protected def refresh(): Long =
        val left = self.refresh()
        val right = that.refresh()
        if left != seenLeft || right != seenRight then
          value = (self.current, that.current)
          seenLeft = left
          seenRight = right
          version += 1
        version

      protected def current: (A, B) = value
```

Similarly, `State` maintains a version number that `set` increments.
Its `refresh` is trivial, as a source is always up to date.

```scala mdoc:silent
class State[A](initialValue: A) extends Signal[A]:
  private var value: A = initialValue
  private var version: Long = 0

  protected def refresh(): Long = version

  protected def current: A = value

  def set(newValue: A): Unit =
    value = newValue
    version += 1

  def update(f: A => A): Unit =
    set(f(value))

object Signal:
  def apply[A](value: A): State[A] =
    State(value)
```

This code passes all our tests, so we can be confident we haven't changed the semantics.
However, we were motivated by the desire to reduce excess computation.
How does this version perform?

```scala mdoc:reset:invisible
// Full version of code, as we split it across blocks for ease of exposition and it doesn't work as written
import scala.compiletime.uninitialized

/** Pull-based caching. Each signal caches its value, and remembers the version
  * of its upstream signals that the value was computed from. Reading a signal
  * first asks its upstream signals for their versions, which brings them up to
  * date, and only recomputes if a version has changed.
  */
trait Signal[A]:
  self =>

  /** Bring this signal up to date and return its version. The version changes
    * whenever the value may have changed.
    */
  protected def refresh(): Long

  /** The value as of the most recent refresh. */
  protected def current: A

  def get: A =
    refresh()
    current

  def map[B](f: A => B): Signal[B] =
    new Signal[B]:
      private var value: B = uninitialized
      private var version: Long = 0
      // Version of upstream the value was computed from. -1 means never.
      private var seen: Long = -1

      protected def refresh(): Long =
        val upstream = self.refresh()
        if upstream != seen then
          value = f(self.current)
          seen = upstream
          version += 1
        version

      protected def current: B = value

  def product[B](that: Signal[B]): Signal[(A, B)] =
    new Signal[(A, B)]:
      private var value: (A, B) = uninitialized
      private var version: Long = 0
      private var seenLeft: Long = -1
      private var seenRight: Long = -1

      protected def refresh(): Long =
        val left = self.refresh()
        val right = that.refresh()
        if left != seenLeft || right != seenRight then
          value = (self.current, that.current)
          seenLeft = left
          seenRight = right
          version += 1
        version

      protected def current: (A, B) = value

class State[A](initialValue: A) extends Signal[A]:
  private var value: A = initialValue
  private var version: Long = 0

  protected def refresh(): Long = version

  protected def current: A = value

  def set(newValue: A): Unit =
    value = newValue
    version += 1

  def update(f: A => A): Unit =
    set(f(value))

object Signal:
  def apply[A](value: A): State[A] =
    State(value)
```

We can set up the same diamond pattern as before:

```scala mdoc:silent
var count = 0

val x = Signal(1)
val y = x.map { v =>
  count += 1
  v + 1
}
val z = y.product(y).map { (l, r) =>
  count += 1
  l + r
}
```

Now let's get the value of `z` twice and see how much work we do.
Previously, `count` was 3 the first time we called `z.get`, and 6 after the second call.

```scala mdoc
z.get
count
z.get
count
```

We do only 2 units of work for the first call to `z.get`, as we avoid repeating work in the diamond.
We do no additional work on the second call, whereas the baseline version repeated all the work.
This demonstrates that our caching is doing its job.

Finally, let's call `x.set` and see what happens.

```scala mdoc
x.set(2)
z.get
count
```

We see that `z` has changed as expected. Additionally, `count` increases by 2 as `y` and `z` are each recomputed once.
This demonstrates that caching has not broken updates, just reduced them when they are not necessary.

Our first version of caching is a big improvement.
We have reduced recomputation to once per change, not once per use.
However, there are still improvements to be made.
We saw that a full graph traversal is required on every `get`, to check the version numbers.
Worse, the traversal follows every path, so in the diamond `y` is checked twice on every `get`. A chain of diamonds would do an exponential amount of checking, though checking is much cheaper than recomputing.
We could avoid all of this if sources could tell their downstream dependents they have changed.
That's what we'll look at next.
