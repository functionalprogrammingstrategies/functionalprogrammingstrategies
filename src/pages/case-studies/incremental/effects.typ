== Effects
<sec:case-study:incremental:effects>

Lazy evaluation is a defining feature of signals.
However, there are situations where we need eager evaluation.
Consider the user interface example we're been running with.
The user interface should be redrawn whenever it changes.
How can we arrange this?
We could poll `get` in a loop,
but this would be extremely wasteful as almost every call would find nothing has changed.
What we want is something like a signal, except it runs whenever its dependencies change instead of waiting until it is read.
This is an *effect*.

Effects are the eager counterpart to lazy signals.
Push-pull pushes invalidation down the graph when a source changes.
An effect turns that push into an action:
when an effect is invalidated, it runs, and pulls the values it needs.

```scala mdoc:invisible
// Dynamic dependencies from the previous section, plus foreach and the
// first version of Effect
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

  def foreach(f: A => Unit): Effect =
    Effect(self, () => f(self.get))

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

class Effect(signal: Signal[?], action: () => Unit) extends Listener:
  signal.subscribe(this)
  action()

  def invalidate(): Unit =
    action()

  def dispose(): Unit =
    signal.unsubscribe(this)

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


=== A First Effect

We'll create an effect with a method on `Signal` called `foreach`.
In Scala `foreach` is the conventional name for a method that runs a function for its side effects,
which is exactly what an effect does.

```scala
def foreach(f: A => Unit): Effect =
  Effect(self, () => f(self.get))
```

Notice that `foreach` returns an `Effect`, not `Unit`.
An `Effect` is not a `Signal` and so it represents a sink in the dependency graph,
on which no further nodes can depend.
An `Effect`, however, is a `Listener`.
It subscribes to its signal and runs once when it is created,
so we immediately see the current value.
The simplest implementation then runs the action whenever it is invalidated.
We've also added a method `dispose`, which removes the effect from the graph.
Effects imply, well, effects: interactions with the outside world.
Just as we need a way to start those interactions---creating an effect---we need a way to stop them.

```scala
class Effect(signal: Signal[?], action: () => Unit) extends Listener:
  signal.subscribe(this)
  action()

  def invalidate(): Unit =
    action()

  def dispose(): Unit =
    signal.unsubscribe(this)
```

Let's draw our user interface.
We'll record what we draw in a list, rather than drawing on a real screen.

```scala mdoc:silent
var drawn = List.empty[String]

val settingsOpen = Signal(false)
val layout = Signal("normal")
val main = Signal("Main view")
val settings = layout.map(l => s"Settings ($l)")
val view = settingsOpen.flatMap(open => if open then settings else main)

val screen = view.foreach(v => drawn = drawn :+ v)
```

Let's run it and see if it works.

```scala mdoc
drawn
settingsOpen.set(true)
layout.set("compact")
drawn
```

Each change redraws the screen, and we didn't have to poll `get`.
So far so good.
Now let's make a page with a header and a sidebar,
both of which depend on the layout.

```scala mdoc:silent
var pages = List.empty[(String, String)]

val header = layout.map(l => s"$l header")
val sidebar = layout.map(l => s"$l sidebar")
val page = header.product(sidebar)

val pageScreen = page.foreach(p => pages = pages :+ p)
```

What do we draw when the layout changes?

```scala mdoc
layout.set("spacious")
pages
```

We drew the page twice for one change,
and the first time we drew a spacious header with a compact sidebar.
This is a glitch, and unlike the glitches we saw with eager caching,
the user sees it.

The problem is that the effect runs in the middle of invalidation.
When `layout` changes it invalidates `header`, which invalidates `page`, which runs the effect.
The effect calls `get` on `page`,
which recomputes `header` but finds `sidebar` still clean,
because `layout` hasn't got round to invalidating it yet.
`page` is now clean, with a value computed from an out of date sidebar.
Then `layout` invalidates `sidebar`, which invalidates `page` again, and the effect runs a second time.

When we developed push-pull we noted that there were no glitches
because nothing is recomputed until `set` has finished marking signals as dirty.
Our effect breaks that rule, calling `get` before marking has finished.


=== Waiting for Invalidation

The fix is to follow the rule.
When an effect is invalidated it doesn't run immediately.
Instead, it adds itself to a queue of pending effects.
When `set` has finished invalidating, it runs the effects in the queue.
By then all the dirty flags are updated,
so every effect sees consistent values.
An effect that is already in the queue doesn't add itself again,
so an effect runs at most once per change however many paths lead to it.

We're familiar with the idea of staging; that is, dividing our program into different times.
It's one of the core ideas in the interpreter strategy, where we divide the program into two parts:
constructing descriptions and executing those descriptions in the interpreter.
Here we are dividing the interpreter itself into two stages: graph invalidation and running effects.

```scala mdoc:reset:invisible
import scala.collection.mutable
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

  def foreach(f: A => Unit): Effect =
    Effect(self, () => f(self.get))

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

enum Status:
  case Idle, Queued, Disposed

class Effect(signal: Signal[?], action: () => Unit) extends Listener:
  private var status: Status = Status.Idle

  signal.subscribe(this)
  Effect.batch(action())

  def invalidate(): Unit =
    if status == Status.Idle then
      status = Status.Queued
      Effect.pending.enqueue(this)

  private def run(): Unit =
    if status == Status.Queued then
      status = Status.Idle
      action()

  def dispose(): Unit =
    if status != Status.Disposed then
      status = Status.Disposed
      signal.unsubscribe(this)

object Effect:
  private val pending: mutable.Queue[Effect] = mutable.Queue.empty
  private var deferring: Boolean = false

  def batch[A](body: => A): A =
    if deferring then body
    else
      deferring = true
      try body
      finally
        try while pending.nonEmpty do pending.dequeue().run()
        finally deferring = false

class State[A](initialValue: A) extends Signal[A]:
  private var value: A = initialValue

  def get: A = value

  def set(newValue: A): Unit =
    value = newValue
    Effect.batch(invalidateListeners())

  def update(f: A => A): Unit =
    set(f(value))

object Signal:
  def apply[A](value: A): State[A] =
    State(value)
```

An `Effect` now queues itself when invalidated, and runs when its turn in the queue comes.
It is always in one of three states:
idle, waiting for its signal to change;
queued, waiting for its turn;
or disposed, never to run again.

```scala
import scala.collection.mutable

enum Status:
  case Idle, Queued, Disposed

class Effect(signal: Signal[?], action: () => Unit) extends Listener:
  private var status: Status = Status.Idle

  signal.subscribe(this)
  Effect.batch(action())

  def invalidate(): Unit =
    if status == Status.Idle then
      status = Status.Queued
      Effect.pending.enqueue(this)

  private def run(): Unit =
    if status == Status.Queued then
      status = Status.Idle
      action()

  def dispose(): Unit =
    if status != Status.Disposed then
      status = Status.Disposed
      signal.unsubscribe(this)
object Effect:
  private val pending: mutable.Queue[Effect] = mutable.Queue.empty
```

The queued state stops an effect being queued twice.
An effect is idle while its action runs,
so if the action changes something the effect depends on it is queued again.
A disposed effect may still be in the queue,
if another effect disposed of it before its turn came.
It stays there, and `run` skips it.

The queue lives in `Effect`'s companion object,
along with `batch`, which runs a block of code and then the effects that block queued.

```scala
object Effect:
  private val pending: mutable.Queue[Effect] = mutable.Queue.empty
  private var deferring: Boolean = false

  def batch[A](body: => A): A =
    if deferring then body
    else
      deferring = true
      try body
      finally
        try while pending.nonEmpty do pending.dequeue().run()
        finally deferring = false
```

`set` on `State` invalidates its listeners inside a batch,
so effects run once invalidation has finished.

```scala
  def set(newValue: A): Unit =
    value = newValue
    Effect.batch(invalidateListeners())
```

The `deferring` flag records that a batch is running and will run the queue when it finishes.
A batch started while one is running just runs its body.
This matters because an effect may itself call `set`,
which starts a batch while we're running the queue.
If that batch ran the queue we'd run effects in the middle of another effect,
possibly even the same effect.
Instead the effects it queued are picked up by the loop that is already running,
which is why running the queue is a loop and not a single pass.
If effects set signals that trigger each other in a cycle, the loop never ends.
Like an infinite loop anywhere else, that is a bug in our program.
An effect's first run is in a batch too,
so it behaves just like every later run.

Let's try the page again.

```scala mdoc:silent
var pages = List.empty[(String, String)]

val layout = Signal("normal")
val header = layout.map(l => s"$l header")
val sidebar = layout.map(l => s"$l sidebar")
val page = header.product(sidebar)

val pageScreen = page.foreach(p => pages = pages :+ p)
```

```scala mdoc
layout.set("spacious")
pages
```

One change leads to one redraw and no glitches.

We called the constructor method `batch` because a block can make any number of changes.
All the `set` calls an effect makes are grouped this way,
as effects only run once the running effect has finished.
Code outside effects, such as an event handler, can group changes by calling `batch` itself.
When the user resizes a window, for example, the width and height both change.

```scala mdoc:silent
var sizes = List.empty[(Int, Int)]

val width = Signal(80)
val height = Signal(24)
val sizeScreen = width.product(height).foreach(s => sizes = sizes :+ s)
```

```scala mdoc
Effect.batch {
  width.set(120)
  height.set(40)
}
sizes
```

Without the batch we'd also draw `(120, 24)`, a size the window never had.
Real systems usually offer batching, but it's not core to the incremental computing model.

Our tests check that effects see exactly the values the specification says they should:
the value when the effect is created,
and the value after every change to a source the effect currently depends on.
They also check the first version of `Effect` fails this test.


=== Disposing Effects

`dispose` unsubscribes the effect from its signal.
That may remove the signal's last listener,
and then the release we implemented in @sec:case-study:incremental:dynamic does the rest.

```scala mdoc
layout.listenerCount
pageScreen.dispose()
layout.listenerCount
```

Before we dispose of the effect, `layout` has two listeners: `header` and `sidebar`.
Once the effect is disposed, nothing listens to `layout`.
Everything downstream has been released, and can be garbage collected once our program forgets about it.

This puts the problem we were left with at the end of @sec:case-study:incremental:dynamic in a new light.
There we found that a signal only the user reads is never released.
In a system with effects, the long-lived readers are usually effects, not calls to `get`.
A user interface is a collection of effects that draw signals on the screen.
Effects have an explicit lifetime, ending with `dispose`,
so when we no longer need part of the interface we can release everything it used.


=== Effects and Observation

Back in @sec:case-study:incremental:design we justified hidden state by arguing that it is unobservable.
Whatever caches, dirty flags, and listeners we add,
`get` returns the same value as the specification.
Effects strain this argument,
because an effect observes more than a value:
it observes _when_ values change.

Some of what an effect sees is under our control.
Our effects never see a glitch,
and they run at most once for each change or batch.
Other details leak out.
We don't do early cutoff,
so setting a source to the value it already has runs effects anyway.

```scala mdoc:silent
var headers = List.empty[String]
val headerScreen = header.foreach(h => headers = headers :+ h)
```

```scala mdoc
layout.get
layout.set("spacious")
headers
```

The value didn't change, but we drew the header again.
When several effects are queued, the order they run in is observable too,
and we make no promises about this order.
A program that relies on one effect running before another is relying on an accident of the implementation.

Notice what an effect actually records: a sequence of values over time.
That is a stream, and we've arrived back at reactive programming.
Incremental computing deliberately has no notion of time,
which is what lets us hide so much state behind `get`.
Effects are where time comes back in,
at the edge of the system, where it meets the outside world.
This is a good division of labour.
Inside the graph we have values that depend on other values, which we can compute however we like.
At the edges we have effects, where the timing of changes matters, and where we have to be careful.

One last detail.
The queue is global, shared by every effect in our program.
This is common in real systems, and fine while we have a single thread.

We have one problem left from @sec:case-study:incremental:dynamic:
calling `get` inside `map` still gives a signal that goes stale.
In the next section we'll fix it by letting each computation record what it reads.
This removes the need for the combinators,
and turns our signals into something very close to the signals found in modern JavaScript frameworks.
