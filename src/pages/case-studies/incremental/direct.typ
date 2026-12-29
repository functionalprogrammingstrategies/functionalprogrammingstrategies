#import "../../stdlib.typ": narrative-cite
== Direct Style
<sec:case-study:incremental:direct>

In this section we'll remove the combinators.
Instead of building signals with `map`, `product`, and `flatMap`,
we'll write them as ordinary code that calls `get`.
Where we now write

```scala
a.product(b).map((x, y) => x + y)
```

we will write

```scala
Computed { a.get + b.get }
```

This is called *direct style*,
and it's how signals work in most modern JavaScript frameworks.
It's easy to see why it's nicer to use.
It's less obvious how we would think of it,
and how it can work at all.
Rather than present it as a finished design,
we'll see that it follows from a problem in the code we already have.


=== Tracking Dependencies Twice

Here are `map` and `product` from @sec:case-study:incremental:dynamic.

```scala
def map[B](f: A => B): Signal[B] =
  Derived(List(self), () => f(self.get))

def product[B](that: Signal[B]): Signal[(A, B)] =
  Derived(List(self, that), () => (self.get, that.get))
```

Look at what each one gives to `Derived`.
The first argument is the list of upstream signals.
The second is the function that computes the value,
and it calls `get` on exactly the signals in the list.
We're telling `Derived` the same thing twice:
once as a declaration, and once in the code that actually reads the signals.

When a program stores one fact in two places,
the two copies can disagree.
We have already seen this happen.
At the start of @sec:case-study:incremental:dynamic we wrote

```scala
val view = settingsOpen.map(open => if open then settings.get else main.get)
```

The list that `map` builds says that `view` depends on `settingsOpen`.
The function says it depends on `settingsOpen`, and on either `settings` or `main`.
The two copies disagree, and `view` goes stale.
We fixed that example with `flatMap`,
but `flatMap` is just a different way of making the declaration.
Nothing stops us calling `get` inside `map`,
and making the same mistake again.

The usual cure for duplicated information is to keep one copy,
and derive the other from it.
We can't keep the list,
because there is no way to get the computation back from a list of signals.
We can keep the function.
When it runs, it calls `get` on exactly the signals it depends on,
so if we watch it run we can work out the list.
The function is a better source of truth in another way too.
It can read different signals each time it runs,
which is exactly the dynamic dependency we needed `flatMap` for.
A function that calls `get` inside an `if` describes a dynamic dependency without the need for `flatMap`.


=== Calling `get` In Context

To work out a signal's dependencies by watching it run,
every call to `get` must be recorded against the signal that is computing.
This is a problem, as `get` has no way of knowing who called it.
`settings.get` is the same call whether `view` makes it while computing,
another signal makes it,
or we make it at the console.
The information `get` needs isn't in its arguments;
it's in the context it's called from.

This is the situation that contextual abstraction, which we first met in @sec:type-classes, is made for.
We'll pass the context to `get` as a given value.
That value is a `Tracker`, which records the signals that are read.

```scala
final class Tracker:
  def record(signal: Signal[?]): Unit = ???

trait Signal[A]:
  /** The current value, without recording a dependency. */
  def peek: A

  /** The current value, recorded as a dependency. */
  def get(using tracker: Tracker): A =
    tracker.record(this)
    peek
```

The tracker comes from the signal that is computing,
so that signal's computation has to receive a `Tracker` in turn, and make it available as a given.
Scala has a feature for exactly this: a *context function*.
A context function type, written `Tracker ?=> A`,
is like the function type `Tracker => A`,
except that its parameter is a given value inside the function's body.
When a block is passed where a context function is expected,
Scala turns it into a context function for us,
so we don't have to write the parameter at all#footnote[
  We mentioned context functions in the conclusions to @sec:type-classes,
  and used them in @sec:cap.
  #narrative-cite(<odersky17:implicit>) describes their design.
].
This means we can write signals like this:

```scala
val view = Computed {
  if settingsOpen.get then settings.get else main.get
}
```

`Computed` takes a `Tracker ?=> A`.
Each time `view` computes, it creates a fresh tracker,
runs the block with it,
and subscribes to whatever the tracker recorded.

Two consequences are worth pointing out before we implement this.

The first is that `get` now only compiles where a `Tracker` is available.
The mistake we started with no longer compiles.

```scala
settingsOpen.map(open => if open then settings.get else main.get)
// error: No given instance of type Tracker was found
```

The function we pass to `map` has type `A => B`, not a context function,
so there is no `Tracker` inside it.
What used to be a stale signal at runtime is now an error at compile time.
When we really do want to read a signal without depending on it,
including when we read from outside any signal,
we use `peek`.
(Where would we want to use `peek`?
Consider an event handler.
The action taken in the handler might depend on the value of a signal but it shouldn't be a tracking read because we can't rerun the event handler at arbitrary points in time.)

The second is that we aren't giving up anything meaningful with this change.
We gave up a fixed structure when we added `flatMap` in @sec:case-study:incremental:dynamic;
direct style simply extends this to every signal.
This is a concrete example of the difference between applicative and monad:
an applicative's structure is fixed in advance,
while a monad's structure depends on the values it computes.

// TODO: Implementation. Computed with resubscribe (subscribe to new reads,
// then unsubscribe from old ones: FlatMapped's rule for every node);
// combinators as one-liners over Computed; Effect { ... }; mdoc example
// with the settings UI. Footnote: a closure that captures the tracker and
// calls get later escapes the compile-time check; capture checking
// (@sec:cap) is the fix. Tests: same work as Effects.
