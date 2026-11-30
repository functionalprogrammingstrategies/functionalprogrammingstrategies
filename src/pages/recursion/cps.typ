#import "../stdlib.typ": info, warning, solution, exercise
== Continuation-Passing Style
<sec:recursion:cps>

How do we convert the `Tree` sum to use tail calls? Any program can be converted to an equivalent program with all calls in tail position. This conversion is known as *continuation-passing style* or CPS for short. Our first step to understanding CPS is to understand *continuations*.

A continuation is an encapsulation of "what happens next". Let's return to our `Tree` example.

```scala mdoc:silent
enum Tree[A] {
  case Leaf(value: A)
  case Node(left: Tree[A], right: Tree[A])
}

def sum(tree: Tree[Int]): Int =
  tree match {
    case Tree.Leaf(value)       => value
    case Tree.Node(left, right) => sum(left) + sum(right)
  }
```

```scala mdoc:invisible
def leftLeaning(n: Int): Tree[Int] = {
  def loop(n: Int, accum: Tree[Int]): Tree[Int] =
    if n == 0 then accum
    else loop(n - 1, Tree.Node(accum, Tree.Leaf(n)))

  loop(n, Tree.Leaf(0))
}
```

Let's consider the `Node` case.

```scala
case Tree.Node(left, right) => sum(left) + sum(right)
```

What happens next when we call `sum(left)`? Let's give the name `l` to the value returned by the call. The answer is we compute `sum(right)` and add it to `l`. We can represent this as a function, to which we pass `l`:

```scala
(l: Int) => l + sum(right)
```

This is exactly the continuation, reified as a value.

As is often the case, there is a distinction between the concept and the representation.
The concept of continuations always exists in code.
A continuation means "what happens next".
In other words, it is the program's control flow.
There is always some concept of control flow, even if it is just "the program halts".
Usually the continuation is implicit, stored as data on the stack where our program cannot directly access or manipulate it.
We can represent continuations as functions in code.
This transforms the abstract concept of continuations into concrete values in our program, and hence reifies them.

Now that we know about continuations, and their reification as functions, we can move on to continuation-passing style.
In CPS we, as the name suggests, pass around continuations.
Specifically, each function or method takes an extra parameter that is a continuation.
Instead of returning a value it calls that continuation with the value.
This is another example of duality, in this case between returning a value and calling a continuation.

Let's see how this works.
We'll start with a simple example written in the normal style, also known as *direct style*.

```scala mdoc
(1 + 2) * 3
```

To rewrite this in CPS style we need to create replacements for `+` and `*` with the extra continuation parameter.

```scala mdoc:silent
type Continuation = Int => Int

def add(x: Int, y: Int, k: Continuation) = k(x + y)
def mul(x: Int, y: Int, k: Continuation) = k(x * y)
```

Now we can rewrite our example in CPS. `(1 + 2)` becomes `add(1, 2, k)`, but what is `k`, the continuation?
What we do next is multiply the result by `3`. Thus the continuation is `a => mul(a, 3, k2)`.
What is the next continuation, `k2`?
Here the program finishes, so we just return the value with the identity continuation `b => b`.
Put it all together and we get

```scala mdoc
add(1, 2, a => mul(a, 3, b => b))
```

Notice that every continuation call is in tail position in the CPS code.
This means that code written in CPS can potentially consume no stack space.

Now we can return to `sum` for `Tree`.
We are going to CPS it, so we need to add an extra parameter for the continuation.
In this case the continuation accepts and returns the result type of `sum`: `Int`.
As with the accumulator in the previous section, we write the CPS version as an inner method `loop`, so the user of `sum` doesn't have to supply the continuation.

```scala mdoc:reset:silent
enum Tree[A] {
  case Leaf(value: A)
  case Node(left: Tree[A], right: Tree[A])
}

def sum(tree: Tree[Int]): Int = {
  type Continuation = Int => Int

  def loop(tree: Tree[Int], k: Continuation): Int =
    tree match {
      case Tree.Leaf(value) => k(value)
      case Tree.Node(left, right) =>
        loop(left, l => loop(right, r => k(l + r)))
    }

  loop(tree, identity)
}
```

There are two points to note in this code.
The first is the `Leaf` case.
In direct style it returns `value`.
In CPS it passes `value` to the continuation instead.
The second is the `Node` case, which is where the work happens.
We first sum the `left` subtree.
Its continuation then sums the `right` subtree, and the continuation for that adds the two results and passes the sum to `k`, the continuation for the `Node` as a whole.
Notice that the inner continuation needs `l`, the result of summing the `left` subtree, which is not passed to it as a parameter.
It gets access to `l` because it is a closure: it captures `l` from the environment in which it is defined.

Converting code to CPS is tedious and a bit error-prone, so good tests are helpful.
However, it is also quite mechanical.
We work from the inside out, and at each point where we make a call that is not in tail position, we take the rest of the computation and wrap it up in a continuation.

Every call in this method is in tail position.
This means we've moved the stack into the heap: the information that used to live in stack frames is now stored in the closures that implement the continuations.
However Scala cannot convert these calls to tail calls, because they go from `loop` to a continuation and vice versa.
So we still overflow the stack.

```scala
sum(leftLeaning(50000))
// java.lang.StackOverflowError
```

To make the method fully stack safe we need to add *trampolining*, which we'll see in the next section.
Before we get to that, let's look at CPS from another angle.


=== Producers and Consumers

CPS translates function returns into function calls.
When we call a function we send a value to the callee.
When a function returns it sends a value to the continuation.
In both cases one side produces a value and the other side consumes it.
In direct style the consumer of a function's result is implicit: it is whatever code happens to be waiting on the stack.
CPS gives the consumer a name, `k`, and makes it a value we can pass around and manipulate.

Producers and consumers are dual, and this idea goes deep.
We'll see it again when we look at contravariant functors, which transform what a value consumes rather than what it produces, and concretely in the streaming case study in @sec:case-study:reactive.


#exercise[CPS Fold]

In @sec:adt:structural we saw that we can abstract structural recursion into a method called fold.
Here's the fold for `Tree`.

```scala mdoc:reset:silent
enum Tree[A] {
  case Leaf(value: A)
  case Node(left: Tree[A], right: Tree[A])

  def fold[B](leaf: A => B, node: (B, B) => B): B =
    this match {
      case Leaf(value)       => leaf(value)
      case Node(left, right) => node(left.fold(leaf, node), right.fold(leaf, node))
    }
}
```

Your task is to convert `fold` to CPS.

#solution[
The structure is the same as `sum`, but with the problem specific parts, `leaf` and `node`, abstracted out.
The continuation type now uses the type parameter `B` as `fold` returns a `B`.

```scala mdoc:reset:silent
enum Tree[A] {
  case Leaf(value: A)
  case Node(left: Tree[A], right: Tree[A])

  def fold[B](leaf: A => B, node: (B, B) => B): B = {
    type Continuation = B => B

    def loop(tree: Tree[A], k: Continuation): B =
      tree match {
        case Leaf(value) => k(leaf(value))
        case Node(left, right) =>
          loop(left, l => loop(right, r => k(node(l, r))))
      }

    loop(this, identity)
  }
}
```
]
