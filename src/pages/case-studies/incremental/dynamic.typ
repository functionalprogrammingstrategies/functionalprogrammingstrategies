#import "figures.typ"
== Dynamic Dependencies
<sec:case-study:incremental:dynamic>

We have implemented the push-pull algorithm, the foundation for efficient incremental computing.
We'll now look at a first extension to it: adding dynamic dependencies.
That is, allowing signals to join and leave the graph over time.
Dynamic dependencies are required to implement `flatMap`, which we have so far avoided.
This is a change of gear.
Up to now each section has replaced the previous implementation with a better one.
From here on we'll keep push-pull, and add features to it.

```scala mdoc:invisible
// The push-pull implementation from the previous section
import scala.compiletime.uninitialized

trait Listener:
  def invalidate(): Unit

trait Signal[A]:
  self =>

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

class Derived[A](compute: () => A) extends Signal[A], Listener:
  private var value: A = uninitialized
  private var dirty: Boolean = true

  def get: A =
    if dirty then
      value = compute()
      dirty = false
    value

  def invalidate(): Unit =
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


=== Why `flatMap`?

When we met `flatMap` for streams in @sec:case-study:reactive:design,
we described it as a dynamic switch between streams.
The same is true for signals.
Let's return to the user interface we used to motivate incremental computing.
The user's settings can be open or closed.
When they are open we show the settings, which depend on the chosen layout.
When they are closed we show the main view.

```scala mdoc:silent
val settingsOpen = Signal(false)
val layout = Signal("normal")
val main = Signal("Main view")
val settings = layout.map(l => s"Settings ($l)")
```

How do we define the view the user sees?
We don't have `flatMap`, but we can call `get` inside `map`.

```scala mdoc:silent
val view = settingsOpen.map(open => if open then settings.get else main.get)
```

This compiles and seems to work.

```scala mdoc
view.get
settingsOpen.set(true)
view.get
```

Now let's change the layout.

```scala mdoc
layout.set("compact")
view.get
```

The view is out of date.
`map` subscribed `view` to `settingsOpen`, the signal it was given,
but it knows nothing about the calls to `get` inside the function.
When `layout` changes, `settings` is invalidated but `view` is not.
This breaks our specification:
the naive implementation from @sec:case-study:incremental:design would show the compact layout.
Our hidden state has become observable.

The problem is that `view` depends on different signals at different times,
which `map` and `product` can't express.
They take their upstream signals as arguments,
so a signal's place in the graph is fixed when it is created.
This is the distinction between applicatives and monads we saw in @sec:applicatives and @sec:monads.
With `product` the signals are independent,
so we know the whole graph before we compute any values.
With `flatMap` the function receives a value and chooses the next signal from it.
The structure of the graph depends on values,
and so it can change whenever a value changes.

@fig:incremental:dynamic-switch shows this for `view`.

#figure(
  figures.dynamic-switch,
  caption: [`view` (`v`) depends on `settingsOpen` (`o`), and on either `settings` (`s`) or `main` (`m`).
Closing the settings removes `settings`, and with it `layout` (`l`), from `view`'s upstream.],
) <fig:incremental:dynamic-switch>


=== A First `flatMap`

`flatMap` creates a new kind of signal, which we'll call `FlatMapped`.
Like `Derived`, it is both a signal and a listener.
It subscribes to the signal we call `flatMap` on, which we'll call the outer signal.
When it computes its value, it calls the function to choose an inner signal and subscribes to that too.
The only change to `Signal` is the new method,
and that `subscribe` is no longer private, as `FlatMapped` must call it on the inner signal.
We'll also add a method, `listenerCount`, so we can see what is going on.

```scala mdoc:reset:invisible
import scala.compiletime.uninitialized

trait Listener:
  def invalidate(): Unit

trait Signal[A]:
  self =>

  private var listeners: List[Listener] = List.empty

  def subscribe(listener: Listener): Unit =
    listeners = listeners :+ listener

  def listenerCount: Int = listeners.size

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

  def flatMap[B](f: A => Signal[B]): Signal[B] =
    val signal = FlatMapped(self, f)
    self.subscribe(signal)
    signal

class Derived[A](compute: () => A) extends Signal[A], Listener:
  private var value: A = uninitialized
  private var dirty: Boolean = true

  def get: A =
    if dirty then
      value = compute()
      dirty = false
    value

  def invalidate(): Unit =
    if !dirty then
      dirty = true
      invalidateListeners()

class FlatMapped[A, B](outer: Signal[A], f: A => Signal[B])
    extends Signal[B],
      Listener:
  private var value: B = uninitialized
  private var dirty: Boolean = true
  // The signal f chose when we last computed
  private var inner: Option[Signal[B]] = None

  def get: B =
    if dirty then
      val next = f(outer.get)
      if !inner.exists(_ eq next) then
        next.subscribe(this)
        inner = Some(next)
      value = next.get
      dirty = false
    value

  def invalidate(): Unit =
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

```scala
  def flatMap[B](f: A => Signal[B]): Signal[B] =
    val signal = FlatMapped(self, f)
    self.subscribe(signal)
    signal

class FlatMapped[A, B](outer: Signal[A], f: A => Signal[B])
    extends Signal[B],
      Listener:
  private var value: B = uninitialized
  private var dirty: Boolean = true
  // The signal f chose when we last computed
  private var inner: Option[Signal[B]] = None

  def get: B =
    if dirty then
      val next = f(outer.get)
      if !inner.exists(_ eq next) then
        next.subscribe(this)
        inner = Some(next)
      value = next.get
      dirty = false
    value

  def invalidate(): Unit =
    if !dirty then
      dirty = true
      invalidateListeners()
```

Does push-pull still work?
It relies on the invariant that everything downstream of a dirty signal is dirty.
We argued that this holds because a signal becomes clean only by computing,
and computing calls `get` on everything upstream first.
A `FlatMapped` signal doesn't call `get` on every signal it has ever subscribed to,
only on the outer signal and the current inner signal.
An old inner signal may be dirty while the `FlatMapped` signal is clean.
That's fine, because the old inner signal is no longer upstream.
The invariant holds for the signals that are.

Let's try the user interface again,
this time counting how often `view` chooses a signal.

```scala mdoc:silent
var count = 0

val settingsOpen = Signal(false)
val layout = Signal("normal")
val main = Signal("Main view")
val settings = layout.map(l => s"Settings ($l)")
val view = settingsOpen.flatMap { open =>
  count += 1
  if open then settings else main
}
```

```scala mdoc
view.get
settingsOpen.set(true)
view.get
layout.set("compact")
view.get
```

The view now follows the layout.
What happens if we close the settings and then change the layout?

```scala mdoc
settingsOpen.set(false)
view.get
count
layout.set("spacious")
view.get
count
```

The value is correct, but `view` chose again although the settings aren't shown.
It is still subscribed to `settings`, so a change to the layout still invalidates it.
This is the opposite of a stale cache.
We invalidate more than we need to, never less,
so `flatMap` is correct but wasteful.

The waste grows.
`settings` is a signal we created once, up front.
Often the function passed to `flatMap` creates a new signal each time it is called.

```scala mdoc:silent
val view2 = settingsOpen.flatMap { open =>
  if open then layout.map(l => s"Settings ($l)") else main
}
```

Let's open and close the settings ten times, looking at the view each time.

```scala mdoc
(1 to 10).foreach { i =>
  settingsOpen.set(i % 2 == 0)
  view2.get
}
layout.listenerCount
```

`layout` has a listener for every settings signal we have ever created:
`settings`, and one for each of the five times `view2` opened the settings.
Most of them will never be read again,
but `layout` refers to them, so they can't be garbage collected,
and every change to the layout invalidates them.
We have a memory leak.


=== Unsubscribing

To fix the leak, a `FlatMapped` signal must unsubscribe from an inner signal when it chooses a different one.
So we need a method to remove a listener.
To remove a listener we must be able to find it in the list,
which is why `Listener` is a trait rather than a function `() => Unit`.
Functions have no useful notion of equality,
so trying to remove one would silently do nothing.
Listeners are objects, and we can compare them by identity using `eq`.
We remove only one subscription,
as a listener can subscribe more than once.
`y.product(y)`, for example, subscribes to `y` twice.

Unsubscribing from the old inner signal isn't enough on its own.
The `FlatMapped` signal stops listening to the old settings signal,
but the old settings signal is still listening to `layout`.
Nothing reads it, but it is still in the graph.
When a signal loses its last listener, nothing downstream depends on it,
so it should unsubscribe from everything upstream in turn.
That may remove the last listener from an upstream signal,
which unsubscribes in turn, and so on.
The subscriptions act as reference counts.

A signal released in this way can no longer be told about changes,
so it must mark itself dirty.
The user might still hold a reference to it and call `get`,
so it must be able to subscribe again.
The simplest way to arrange this is for signals to subscribe when they compute, not when they are created.
Every signal starts dirty, so it computes, and subscribes, the first time it is read.
This gives us a second invariant: a clean signal is subscribed to everything it read when it computed.

To unsubscribe from its upstream signals, a `Derived` signal must know what they are.
Until now they were hidden inside its `compute` function.
Now we pass them explicitly.

```scala mdoc:reset:invisible
import scala.compiletime.uninitialized

trait Listener:
  def invalidate(): Unit

trait Signal[A]:
  self =>

  private var listeners: List[Listener] = List.empty

  def subscribe(listener: Listener): Unit =
    listeners = listeners :+ listener

  def unsubscribe(listener: Listener): Unit =
    val idx = listeners.indexWhere(_ eq listener)
    if idx >= 0 then
      listeners = listeners.patch(idx, Nil, 1)
      if listeners.isEmpty then disconnect()

  protected def disconnect(): Unit = ()

  def listenerCount: Int = listeners.size

  protected def invalidateListeners(): Unit =
    listeners.foreach(_.invalidate())

  def get: A

  def map[B](f: A => B): Signal[B] =
    Derived(List(self), () => f(self.get))

  def product[B](that: Signal[B]): Signal[(A, B)] =
    Derived(List(self, that), () => (self.get, that.get))

  def flatMap[B](f: A => Signal[B]): Signal[B] =
    FlatMapped(self, f)

class Derived[A](upstream: List[Signal[?]], compute: () => A)
    extends Signal[A],
      Listener:
  private var value: A = uninitialized
  private var dirty: Boolean = true
  private var connected: Boolean = false

  def get: A =
    if dirty then
      if !connected then
        upstream.foreach(_.subscribe(this))
        connected = true
      value = compute()
      dirty = false
    value

  def invalidate(): Unit =
    if !dirty then
      dirty = true
      invalidateListeners()

  override protected def disconnect(): Unit =
    if connected then
      connected = false
      dirty = true
      upstream.foreach(_.unsubscribe(this))

class FlatMapped[A, B](outer: Signal[A], f: A => Signal[B])
    extends Signal[B],
      Listener:
  private var value: B = uninitialized
  private var dirty: Boolean = true
  private var connected: Boolean = false
  private var inner: Option[Signal[B]] = None

  def get: B =
    if dirty then
      if !connected then
        outer.subscribe(this)
        connected = true
      val next = f(outer.get)
      inner match
        case Some(current) if current eq next =>
          value = next.get
        case old =>
          next.subscribe(this)
          value = next.get
          old.foreach(_.unsubscribe(this))
          inner = Some(next)
      dirty = false
    value

  def invalidate(): Unit =
    if !dirty then
      dirty = true
      invalidateListeners()

  override protected def disconnect(): Unit =
    if connected then
      connected = false
      dirty = true
      outer.unsubscribe(this)
      inner.foreach(_.unsubscribe(this))
      inner = None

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

Here are the changes to `Signal`.
`unsubscribe` calls `disconnect` when the last listener goes.
`disconnect` does nothing by default, which is right for `State`,
as a source has nothing upstream to unsubscribe from.
`map` and `product` no longer subscribe.
They just pass their upstream signals to `Derived`.

```scala
  def unsubscribe(listener: Listener): Unit =
    // Compare by identity: listeners are objects, not values
    val idx = listeners.indexWhere(_ eq listener)
    if idx >= 0 then
      listeners = listeners.patch(idx, Nil, 1)
      if listeners.isEmpty then disconnect()

  /** Called when the last listener unsubscribes. */
  protected def disconnect(): Unit = ()

  def map[B](f: A => B): Signal[B] =
    Derived(List(self), () => f(self.get))

  def product[B](that: Signal[B]): Signal[(A, B)] =
    Derived(List(self, that), () => (self.get, that.get))

  def flatMap[B](f: A => Signal[B]): Signal[B] =
    FlatMapped(self, f)
```

`Derived` remembers whether it is subscribed.
It subscribes before it computes, if it isn't already,
and unsubscribes and marks itself dirty when it is disconnected.

```scala
class Derived[A](upstream: List[Signal[?]], compute: () => A)
    extends Signal[A],
      Listener:
  private var value: A = uninitialized
  private var dirty: Boolean = true
  private var connected: Boolean = false

  def get: A =
    if dirty then
      if !connected then
        upstream.foreach(_.subscribe(this))
        connected = true
      value = compute()
      dirty = false
    value

  def invalidate(): Unit =
    if !dirty then
      dirty = true
      invalidateListeners()

  override protected def disconnect(): Unit =
    if connected then
      connected = false
      // Nothing tells us about changes now, so we can't trust our value
      dirty = true
      upstream.foreach(_.unsubscribe(this))
```

`FlatMapped` follows the same pattern,
except that its upstream signals are the outer signal and whichever inner signal it last chose.
When it chooses a new inner signal it subscribes to it, computes it, and only then unsubscribes from the old one.
The order matters when the old and new inner signals share upstream signals.
If we unsubscribed first, a shared signal could lose its last listener and be released,
only to subscribe again and recompute moments later.

```scala
class FlatMapped[A, B](outer: Signal[A], f: A => Signal[B])
    extends Signal[B],
      Listener:
  private var value: B = uninitialized
  private var dirty: Boolean = true
  private var connected: Boolean = false
  // The signal f chose when we last computed
  private var inner: Option[Signal[B]] = None

  def get: B =
    if dirty then
      if !connected then
        outer.subscribe(this)
        connected = true
      val next = f(outer.get)
      inner match
        case Some(current) if current eq next =>
          value = next.get
        case old =>
          next.subscribe(this)
          value = next.get
          old.foreach(_.unsubscribe(this))
          inner = Some(next)
      dirty = false
    value

  def invalidate(): Unit =
    if !dirty then
      dirty = true
      invalidateListeners()

  override protected def disconnect(): Unit =
    if connected then
      connected = false
      dirty = true
      outer.unsubscribe(this)
      inner.foreach(_.unsubscribe(this))
      inner = None
```

Let's run our examples again.

```scala mdoc:silent
var count = 0

val settingsOpen = Signal(false)
val layout = Signal("normal")
val main = Signal("Main view")
val settings = layout.map(l => s"Settings ($l)")
val view = settingsOpen.flatMap { open =>
  count += 1
  if open then settings else main
}
```

```scala mdoc
view.get
settingsOpen.set(true)
view.get
layout.set("compact")
view.get
settingsOpen.set(false)
view.get
count
layout.set("spacious")
view.get
count
```

This time changing the layout while the settings are closed causes no work.
When `view` switched to `main`, it unsubscribed from `settings`.
That was the last listener on `settings`, so `settings` unsubscribed from `layout`.
If we read `settings` directly, it subscribes again and catches up.

```scala mdoc
layout.listenerCount
settings.get
layout.listenerCount
```

Now the example that leaked.

```scala mdoc:silent
val view2 = settingsOpen.flatMap { open =>
  if open then layout.map(l => s"Settings ($l)") else main
}
```

```scala mdoc
(1 to 10).foreach { i =>
  settingsOpen.set(i % 2 == 0)
  view2.get
}
layout.listenerCount
```

There are two listeners on `layout`.
One is `settings`, which we read in the previous example.
The other is the settings signal `view2` most recently created, which is the one on screen.
Every earlier settings signal was released when `view2` switched away from it.

Our tests confirm that this version agrees with the specification on programs that use `flatMap`,
and that on programs that don't, it does exactly the same work as push-pull.


=== What's Left

We have fixed the leak for signals created inside `flatMap`,
but not for every signal.
A signal is released only when its last listener goes.
A signal that only the user reads, like `view` above, never has a listener,
so it never loses its last one and nothing releases it.
It is referenced by the signals upstream of it,
so it will never be garbage collected,
and it will be invalidated by every change upstream.
Fixing this needs either weak references, which let the garbage collector break the link,
or an explicit way for the user to dispose of a signal.
We'll mention how real systems approach this in @sec:case-study:incremental:conclusions.

We have also not fixed the problem we started with.
Nothing stops us calling `get` inside `map`,
and if we do our signal goes stale just as before.
`flatMap` works because we declare the dependency by returning a signal,
and the combinators are how we tell the library what our signals depend on.
If each call to `get` could record itself as a dependency,
we wouldn't need to declare anything.
We could call `get` wherever we liked, and not need the combinators at all.
We'll get there, but first we'll look at a different problem:
how to make something happen when a signal changes.
