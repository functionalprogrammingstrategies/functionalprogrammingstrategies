#import "figures.typ"
== Implementing Caching

In the previous section we implemented a very basic approach to incremental computing,
and saw that we could make it much more efficient by implementing caching.
In this section we'll do just that, evolving our implementation through lazy caching, to eager caching, and finishing with a push-pull model that gives the best of both worlds.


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
Worse, the traversal follows every path, so in the diamond `y` is checked twice on every `get`.
A chain of diamonds would do an exponential amount of checking, though checking is much cheaper than recomputing.
Next we'll see how to avoid this traversal.


=== Eager Caching

With lazy caching, as we just saw, a call to `get` does a full check of every path from the node to its sources.
This work could be avoided if a source could notify its downstream dependents that it has changed.
*Eager caching*, which we'll explore in this section, does exactly this.
In this model, nodes maintain references to their immediate downstream dependents,
and recompute all downstream caches when a source is updated.
This avoids the checks that lazy caching requires, though we'll find it imposes costs of its own.

Eager caching is the dual of lazy caching.
In lazy caching, updating a source does almost no work, whereas calling `get` checks everything upstream and recomputes whatever is out of date.
In eager caching, updating a source recomputes all downstream caches, whereas calling `get` just returns an already computed value.
You may recall we saw the same relationship between pull-based and push-based streams in @sec:case-study:reactive:other.

The core of eager caching is building the graph of references to downstream nodes.
What does an upstream node need to know about its dependents?
Only that they can be told to recompute.
We'll represent this with an interface called `Listener`.

```scala mdoc:reset:silent
trait Listener:
  /** Called when an upstream signal has changed. */
  def recompute(): Unit
```

To build the graph of references,
each node will keep a list of its listeners.
Nodes that depend on others will implement `Listener`, and subscribe to the nodes immediately upstream.
When a source is set, or a node is told to recompute, it will update its cache and then tell its listeners to recompute.
This will propagate the change throughout the downstream graph, updating all the cached values.
@fig:incremental:eager-push shows an example.

#figure(
  figures.eager-push,
  caption: [Eager caching. `a.set(5)` updates every cache downstream of `a`, so later calls to `get` have nothing to do.],
) <fig:incremental:eager-push>

The signals created by `map` and `product` are both listeners and signals:
they listen to the signals upstream of them, and notify the signals downstream.
They differ only in how they compute their value, so they can share code in one class, `Derived`.
Here's the implementation.

```scala mdoc:silent
trait Signal[A]:
  self =>

  private var listeners: List[Listener] = List.empty

  private def subscribe(listener: Listener): Unit =
    listeners = listeners :+ listener

  protected def notifyListeners(): Unit =
    listeners.foreach(_.recompute())

  def get: A

  def map[B](f: A => B): Signal[B] =
    val signal = Derived(() => f(self.get))
    self.subscribe(signal)
    signal

  def product[B](that: Signal[B]): Signal[(A, B)] =
    val signal = Derived(() => (self.get, that.get))
    self.subscribe(signal)
    that.subscribe(signal)
    signal

/** A signal computed from other signals. */
class Derived[A](compute: () => A) extends Signal[A], Listener:
  private var value: A = compute()

  def get: A = value

  def recompute(): Unit =
    value = compute()
    notifyListeners()

class State[A](initialValue: A) extends Signal[A]:
  private var value: A = initialValue

  def get: A = value

  def set(newValue: A): Unit =
    value = newValue
    notifyListeners()

  def update(f: A => A): Unit =
    set(f(value))

object Signal:
  def apply[A](value: A): State[A] =
    State(value)
```

The version numbers have gone.
They let a signal ask if anything had changed, and now it doesn't need to ask.
Initialization is also simpler.
A `Derived` signal computes its value when it is created, so there is always a value in the cache.

The upstream references haven't gone.
They are inside the `compute` function, which calls `get` on the upstream signals.
The listeners are an addition, so the graph now has references in both directions.

Once again our tests show we haven't changed the results of `get`.
Let's see how much work we do, using the same diamond as before.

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

We haven't called `get` yet, but the work is already done.

```scala mdoc
count
z.get
count
```

Creating the signals takes 2 units of work, and calling `get` adds nothing.
Now let's change `x`.

```scala mdoc
x.set(2)
count
```

That's 3 more units of work, where lazy caching needed only 2.
The extra work comes from `y.product(y)`, which subscribes to `y` twice.
The product is notified twice when `y` changes, and each time it notifies `z`.
So `z` is computed twice for a single change.

We could fix this example by checking for duplicate subscriptions, but that wouldn't solve the underlying problem.
We'll see why if we make a diamond with two different signals in the middle.
This time we'll record the inputs used each time we compute `d`.

```scala mdoc:silent
var inputs = List.empty[(Int, Int)]

val a = Signal(1)
val b = a.map(v => v + 1)
val c = a.map(v => v * 2)
val d = b.product(c).map { (l, r) =>
  inputs = inputs :+ (l, r)
  l + r
}
```

When we create `d` it is computed once, from the initial values of `b` and `c`.
What happens when we change `a`?

```scala mdoc
inputs
a.set(5)
inputs
```

The last entry, `(6, 10)`, is correct.
The one before it, `(6, 2)`, is not.
It combines the new value of `b` with the old value of `c`, and there is no value of `a` for which `b` is `6` and `c` is `2`.
This is a *glitch*: a transient value computed from a mix of old and new inputs.
We mentioned glitches when we discussed push-based streams in @sec:case-study:reactive:other.
@fig:incremental:eager-glitch shows how it happens.
Notifications travel depth first, so `b` notifies everything downstream of it before `c` has heard about the change.

#figure(
  figures.eager-glitch,
  caption: [A glitch. `d` is computed twice for one change, the first time using an out of date value of `c`.],
) <fig:incremental:eager-glitch>

Does this matter?
The glitch is gone by the time `set` returns, so `get` never sees it.
The function we passed to `map`, however, does see it.
If that function has an effect, such as updating a user interface, the user may see the glitch as well.
Even a pure function can be in trouble.
It might rely on a relationship between its inputs that always holds in our specification, such as an index being within the bounds of a list, and fail when a glitch breaks it.
Our hidden state is no longer completely hidden.

Glitches also mean wasted work.
Each diamond doubles the number of notifications passed downstream, so a chain of diamonds is once again exponential.
Lazy caching had the same problem, but there we repeated a cheap check.
Here we repeat the computation itself.

A standard solution to glitches is to recompute signals in *topological order*, meaning a signal is only recomputed once everything upstream of it is up to date.
This also means each signal is computed at most once per change.
We won't implement topological ordering because we're about to find a simpler solution.

Topological ordering wouldn't solve all our problems, though:

- We recompute values that nobody reads.
  Every `set` recomputes everything downstream of the source.
  If we call `set` a hundred times before we call `get`, the work done by the first ninety-nine calls is wasted.

- Signals are never released.
  A signal is referenced by everything it listens to, so it cannot be garbage collected while its sources are in use.
  Even if our program has forgotten about it, it will be recomputed on every change.

So is eager caching worse than lazy caching?
Not always.
If we change sources rarely and read signals often, it's very useful that `get` is free.
If we change sources often and read only a few signals, lazy caching does less work.
Each is wasteful where the other is efficient.

Look at what each does well, though.
Eager caching is good at finding out what has changed, because sources tell their dependents.
Lazy caching is good at deciding what to recompute, because it waits until a value is needed.
These are different tasks, and we can combine these approaches to get the best of both worlds.
That's what we'll tackle next, with push-pull caching.


=== Push-Pull Caching

In push-pull caching we'll take the best of lazy and eager caching to create an implementation that avoids the wasted work of both.
Lazy caching only recomputes caches when values are needed; that is, when `get` is called. Furthermore, lazy caching does not suffer from glitches.
However, its approach to checking the validity of caches is inefficient.
Eager caching is efficient at finding nodes that need to be updated, but eagerly recomputing caches is both inefficient and leads to glitches.
The core insight is to separate cache invalidation from updating the caches.
We will eagerly invalidate caches and lazily recompute them.
This gives us an efficient algorithm that is free of glitches.
@fig:incremental:push-pull shows how it works.
Calling `set` marks everything downstream as *dirty*, meaning its cached value may be out of date, but doesn't recompute anything.
Calling `get` then recomputes only the dirty signals it needs.
Notice that `e` is still dirty at the end, because nobody has asked for its value.

#figure(
  figures.push-pull,
  caption: [Push-pull caching. `a.set(10)` marks signals as dirty, and `d.get` recomputes only those that `d` needs.],
) <fig:incremental:push-pull>

The code is a simple adaptation of eager caching.
We start by renaming the `recompute` method on `Listener` to `invalidate`,
to represent that we now use this method to invalidate caches, not recompute them.

```scala mdoc:reset:silent
trait Listener:
  /** Called when an upstream signal may have changed. */
  def invalidate(): Unit
```

The logic for subscription and updates is the same, except `Derived` now holds a boolean flag, `dirty`, indicating if its cached value is invalid, and sets that flag when the `Listener` is invoked.

The other change is to `get`.
It now checks the flag.
If the signal is clean it returns the cached value immediately.
If it is dirty it recomputes the value, which calls `get` on the signals upstream.

```scala mdoc:silent
import scala.compiletime.uninitialized

trait Signal[A]:
  self =>

  /** Invalidated when this signal's value may have changed. */
  private var listeners: List[Listener] = List.empty

  private def subscribe(listener: Listener): Unit =
    listeners = listeners :+ listener

  protected def invalidateListeners(): Unit =
    listeners.foreach(_.invalidate())

  def get: A

  def map[B](f: A => B): Signal[B] =
    val signal = Derived(() => f(self.get))
    self.subscribe(signal)
    signal

  def product[B](that: Signal[B]): Signal[(A, B)] =
    val signal = Derived(() => (self.get, that.get))
    self.subscribe(signal)
    that.subscribe(signal)
    signal

/** A signal computed from other signals. */
class Derived[A](compute: () => A) extends Signal[A], Listener:
  private var value: A = uninitialized
  // Starts dirty, as the value has never been computed
  private var dirty: Boolean = true

  def get: A =
    if dirty then
      value = compute()
      dirty = false
    value

  def invalidate(): Unit =
    // If already dirty, everything downstream is already dirty (the
    // invariant) so we can stop here
    if !dirty then
      dirty = true
      invalidateListeners()

class State[A](initialValue: A) extends Signal[A]:
  private var value: A = initialValue

  def get: A = value

  def set(newValue: A): Unit =
    value = newValue
    invalidateListeners()

  def update(f: A => A): Unit =
    set(f(value))

object Signal:
  def apply[A](value: A): State[A] =
    State(value)
```

`invalidate` stops when it reaches a signal that is already dirty.
This is safe because of an invariant: everything downstream of a dirty signal is also dirty.
Signals start dirty, and a signal only becomes clean by computing its value, which first calls `get` on everything immediately upstream.
So a clean signal never has a dirty signal upstream of it.

We can now see why there are no glitches.
Nothing is recomputed until `set` has finished marking signals as dirty, so there is no danger of mistaking an old value for a new one.
When we do recompute, `get` brings a signal's inputs up to date before computing the signal itself.
This is exactly the topological order we discussed for eager caching, but we didn't have to implement it.
It falls out of the recursive calls to `get`.

Let's check this with the example that caused a glitch in eager caching.

```scala mdoc:silent
var inputs = List.empty[(Int, Int)]

val a = Signal(1)
val b = a.map(v => v + 1)
val c = a.map(v => v * 2)
val d = b.product(c).map { (l, r) =>
  inputs = inputs :+ (l, r)
  l + r
}
```

Signals are no longer computed when they are created, so we call `get` both before and after changing `a`.

```scala mdoc
d.get
a.set(5)
d.get
inputs
```

The glitch, `(6, 2)`, has gone, and `d` is computed only once for each value of `a`.

How about the amount of work?
Here's our usual diamond.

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

We'll call `get` twice, then change `x` and call `get` again.

```scala mdoc
z.get
count
z.get
count

x.set(2)
count
z.get
count
```

We do 2 units of work for the first `get`, none for the second, none for `set`, and 2 for the final `get`.
This is better than eager caching, but exactly the same as lazy caching.
So what have we gained?

Our count only measures recomputation, and lazy caching already avoided unnecessary recomputation.
What it didn't avoid was checking.
In lazy caching every `get` walks the entire upstream graph, even if nothing has changed.
In push-pull caching, calling `get` on a clean signal checks a single flag.
We have also, finally, dealt with chains of diamonds.
However many paths lead to a signal, it is marked dirty once and recomputed at most once, so the work is no longer exponential.

There are still costs.
Unlike lazy caching, `set` must walk downstream to mark signals as dirty.
Unlike eager caching, the first `get` after a change must recompute values.
The dirty flag itself takes very little memory, but we still have the listeners from eager caching, and with them the problem that signals are never released.
We also assume that everything happens on a single thread.
If one thread could call `set` while another was in the middle of `get`, we could mark a signal as clean when its value was already out of date.

Despite these costs, variations of push-pull caching are widely used in practice (for example, in the JavaScript signals proposal discussed in @sec:case-study:incremental:conclusions).
It might look like a clever algorithm if we met it fully formed, but we arrived at it in small steps.
Lazy caching came from adding a cache to our pull-based implementation, and eager caching is its dual.
Push-pull caching comes from noticing that each does one task well, and separating those tasks.
