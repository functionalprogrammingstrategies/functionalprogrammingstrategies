#import "../../stdlib.typ": href
#import "figures.typ"
== Designing Incremental Computing
<sec:case-study:incremental:design>

We're going to design our incremental computing library by applying strategies, as we did in @sec:case-study:reactive:design.
I'll once again note that reading the literature is a very appropriate strategy to use (see the literature review in @sec:case-study:incremental:conclusions), but we're going to take the harder route and work from first principles.

All the code in this case study is in the book's #href("https://github.com/functionalprogrammingstrategies/code/tree/main/incremental")[code repository].
The implementations are short enough to show in full,
but the repository also has the tests we'll use to check them.


=== The Interface

We'll start with the API.
Incremental computing is very similar to reactive programming, so we can use a similar API.
Combinators that don't carry across to incremental computing would be ones that work with some notion of time.
For example, methods that throttle changes, or apply an operation over a time window, would not carry over.
We didn't implement any like this, so we can carry across the combinators without change.
Following JavaScript naming conventions, we'll call our basic type `Signal` and our initial API will be

```scala mdoc:silent
trait Signal[A]:
  def get: A

  def map[B](f: A => B): Signal[B]

  def product[B](that: Signal[B]): Signal[(A, B)]
```

Notice the one major change from `Stream`: the interpreter is `get`, which simply returns the current value of the `Signal`, instead of `foldLeft`.
This is because a `Signal` has no notion of time, and so there is no history of values to fold over.
As with `Stream`, we're leaving out `flatMap` for now.
It will turn out to be more interesting for signals than it was for streams,
and we'll return to it once we have the basics working.

We have an interpreter and some combinators, but no constructors.
The simplest constructor creates a `Signal` from an initial value:

```scala
object Signal:
  def apply[A](value: A): Signal[A]
```

There's a problem here.
The whole point of incremental computing is responding to change,
but our API has no way to change anything.
We'll solve the problem by creating a subtype of `Signal` called `State`,
which adds methods to change its value.

```scala mdoc:silent
trait State[A] extends Signal[A]:
  def set(newValue: A): Unit

  def update(f: A => A): Unit
```

Now our constructor can return `State` instead of `Signal`.

```scala
object Signal:
  def apply[A](value: A): State[A]
```

A `State` is a *source*, using the same term we used for streams.
It's where change enters the system.
Every other `Signal` is built from sources using `map` and `product`,
so the signals form a graph of dependencies with sources at the top.
We'll borrow more terms from streams to talk about this graph:
the signals a `Signal` reads from are *upstream* of it,
and the signals that read from it are *downstream*.

#figure(
  figures.example-graph,
  caption: [A graph of signals. Sources are drawn as squares, and arrows point downstream.],
) <fig:incremental:example-graph>

You might object that `set` isn't functional.
It's a method that exists only to mutate state, and it breaks substitution:
calling `get` twice on the same `Signal` can return two different values.
This is true, but it's the same kind of state we met with `fromIterator` in @sec:case-study:reactive:state.
It belongs to the outside world, not to our program.
A user typing into a form changes the world,
and incremental computing exists to respond to changes like this.

We discussed state's place in the functional programming paradigm in @sec:what-is-fp.
We said that the goal of functional programming is to maintain local reasoning and composition.
State itself is not a problem.
Indeed it is essential: a program that does not interact with the stateful outside world is useless.
What is a problem is when we use state in a way that prevents local reasoning.

Incremental computing is an approach to managing state that maintains local reasoning.
It acknowledges that stateful values are important, and allows us to express dependencies on those values.
It then automatically updates the dependencies when the state changes.
So, for example, if we say that `C1 = A1 + B1` then this is always true, even as `A1` and `B1` change, at least as far as our program can observe.
This in turn defines the semantics of the library: the value of a signal should be completely determined by the current values of its sources.


=== A First Implementation

We could implement `Signal` by reification, but we saw an extensive case study using that approach in @sec:case-study:reactive.
Instead we'll take a codata approach.

```scala mdoc:reset
trait Signal[A]:
  self =>

  def get: A

  def map[B](f: A => B): Signal[B] =
    new Signal[B]:
      def get: B = f(self.get)

  def product[B](that: Signal[B]): Signal[(A, B)] =
    new Signal[(A, B)]:
      def get: (A, B) = (self.get, that.get)

class State[A](initialValue: A) extends Signal[A]:
  private var value: A = initialValue

  def get: A = value

  def set(newValue: A): Unit =
    value = newValue

  def update(f: A => A): Unit =
    value = f(value)

object Signal:
  def apply[A](value: A): State[A] =
    State(value)
```

Apart from the variable inside `State`, there is no state here at all.
Calling `get` on a `Signal` calls `get` on everything upstream of it,
and computes its result from scratch.

We can check our implementation with some simple examples, such as adding two numbers.

```scala mdoc:silent
val a = Signal(1)
val b = Signal(2)
val c = a.product(b)
val d = c.map((a, b) => a + b)
val e = c.map((a, b) => a * b)
```

It calculates the correct values, and recalculates when a source changes.

```scala mdoc
d.get
e.get

a.set(5)

d.get
e.get
```

This implementation is so simple it's hard to see how it could be wrong.
It is a direct transcription of the semantics:
the value of a signal is what you get by evaluating it with the current values of the sources.
Remember this, as it will be very useful later.


=== How Much Work?

So, are we done?
Our implementation only does work when we call `get`, which sounds efficient.
However, when it does work it does far more than it needs to.
Let's measure how much, by counting how many times our functions are called.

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

Here `y` is used twice by `z`, forming a shape known as a *diamond*.

#figure(
  figures.diamond,
  caption: [A diamond: `z` uses `y` twice.],
) <fig:incremental:diamond>

Now let's get the value of `z`.

```scala mdoc
z.get
count
```

We computed `z` once and `y` twice, once for each time `z` uses it.
What happens if we ask again, without changing anything?

```scala mdoc
z.get
count
```

We did all the work again.
There are two kinds of waste here.
The first is that we recompute signals whose sources haven't changed.
Nothing changed between the two calls to `get`, so the second call should have done no work at all.
The second is that we recompute a shared signal every time it's used,
so `y` is computed twice for every value of `z`.
In a larger graph these costs multiply.
Each diamond doubles the work for everything above it,
so a graph built from a chain of diamonds can do an exponential amount of work.

#figure(
  figures.naive-get,
  caption: [What `z.get` computes in the first implementation. Each use of `y` is computed separately, so the diamond becomes a tree.],
) <fig:incremental:naive-get>

The fix for both problems seems obvious:
remember values we've already computed, and only compute them again when something upstream has changed.
Remembering values, though, means state.
Not state in the world, like `set`,
but state inside our implementation that lasts from one call to `get` to the next.
This may make you uncomfortable.
In @sec:case-study:reactive:state we said that state within the interpreter should not last from one call of the interpreter to the next,
and we are explicitly breaking that rule here.

Why can state last across runs of the interpreter here, when it couldn't for streams?
The difference is time.
A stream has a notion of time in its model.
If we build a stream from `List(1, 2, 3)`, each run of the interpreter should see `1`, then `2`, then `3`.
The state inside the stream interpreter records how far a run has got through the list.
This is part of the meaning of a run, so if it leaks into the next run we get a different result.
Incremental computing has no notion of time in its model.
Change comes from outside, through `set` and `update`,
and the value of a signal is determined only by the current values of its sources.
The state we're adding only remembers values that the sources already determine,
so it can't change any result.

This is a particular case of a principle from @sec:what-is-fp: state is fine so long as it is unobservable.
Take, for example, the method `sum` below.

```scala mdoc:silent
def sum(numbers: List[Int]): Int = {
  var total = 0
  numbers.foreach(x => total = total + x)
  total
}
```

The implementation is stateful.
However, this state cannot be observed from outside the method, so it is as if the state doesn't exist.

We will do the same with our implementation of incremental computing.
So long as `get` always returns exactly what our first implementation would return,
the state will be invisible to the user.
Essentially all we are doing is trading space, the memory used to remember values, for time, the work we no longer repeat#footnote[
    This is an example of the classic space-time tradeoff found in many areas of computing. For example, compression trades time (to compress and decompress the data) for space (the reduced size of the data).
].

This is where our simple implementation shows its value.
It's so obviously correct that we can treat it as the specification for every implementation that follows.
The tests in the code repository generate random graphs of signals and random sequences of `set` and `get`,
and check that each new implementation agrees with the specification on all of them.
They also count the work each implementation does,
so we can see exactly the improvement each change brings.
Let's go save some work!

/*
Notes from the earlier draft, for later sections:

Dependencies update when they are observed by calling `get`. In other words, we
have lazy semantics. We only *initiate* recomputation when we need a value, but
we recompute far more than necessary.

The dual, eager evaluation, seems a natural approach to try but this just
pushes the problem around. Now we recompute whenever a dependency changes.
Still does too much work. Recompute values that are never needed.

What about: eagerly mark what needs recomputing, but only recompute when
needed. Eager / lazy or push-pull following reactive terminology. A classic
space-time tradeoff: use more memory to avoid computation.

How do we implement? Pull: demands flow from downstream to upstream and results
flow upstream to downstream. Push inverts this. CPS. Listeners.

Critically relies on single threaded assumption.
*/
