#import "../stdlib.typ": info, warning, solution, exercise
== Trampolining
<sec:recursion:trampolining>

Earlier we said that CPS utilizes the duality between function calls and returns: instead of returning a value we call a function with a value. This allows us to transform our code so it only has calls in tail positions. However, we still have a problem with stack safety. Scala's runtimes don't support full tail calls, so calls from a continuation to `loop` or from `loop` to a continuation will use a stack frame. We can use this same duality to avoid using the stack by, instead of making a call, returning a value that reifies the call we want to make. This idea is the core of trampolining. Let's see it in action, which will help clear up what exactly this all means.

Our first step is to reify all the method calls made by `loop` and the continuations.
There are three cases: calls to `loop`, calls to a continuation, and, to avoid an infinite loop, the case when we're done.

```scala
type Continuation = Int => Call

enum Call {
  case Loop(tree: Tree[Int], k: Continuation)
  case Continue(value: Int, k: Continuation)
  case Done(value: Int)
}
```

Now we update `loop` to return instances of `Call` instead of making the calls directly.

```scala
def loop(tree: Tree[Int], k: Continuation): Call =
  tree match {
    case Tree.Leaf(value) => Call.Continue(value, k)
    case Tree.Node(left, right) =>
      Call.Loop(
        left,
        l => Call.Loop(right, r => Call.Continue(l + r, k))
      )
  }
```

This gives us a `loop` that returns values instead of making calls, and so does not consume stack space.
However, we need to actually make these calls at some point, and doing this is the job of the trampoline.
The trampoline is simply a tail recursive loop that makes calls until it reaches `Done`.

```scala
def trampoline(next: Call): Int =
  next match {
    case Call.Loop(tree, k)     => trampoline(loop(tree, k))
    case Call.Continue(value, k) => trampoline(k(value))
    case Call.Done(value)        => value
  }
```

Now every call has a corresponding return, so the stack usage is limited.
Our method can handle a tree of any depth, up to the limits of available memory.

Here's the complete code for reference.

```scala mdoc:reset:silent
enum Tree[A] {
  case Leaf(value: A)
  case Node(left: Tree[A], right: Tree[A])
}

def sum(tree: Tree[Int]): Int = {
  type Continuation = Int => Call

  enum Call {
    case Loop(tree: Tree[Int], k: Continuation)
    case Continue(value: Int, k: Continuation)
    case Done(value: Int)
  }

  def loop(tree: Tree[Int], k: Continuation): Call =
    tree match {
      case Tree.Leaf(value) => Call.Continue(value, k)
      case Tree.Node(left, right) =>
        Call.Loop(
          left,
          l => Call.Loop(right, r => Call.Continue(l + r, k))
        )
    }

  def trampoline(next: Call): Int =
    next match {
      case Call.Loop(tree, k)      => trampoline(loop(tree, k))
      case Call.Continue(value, k) => trampoline(k(value))
      case Call.Done(value)        => value
    }

  trampoline(loop(tree, value => Call.Done(value)))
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

We can now sum the tree that previously overflowed the stack.

```scala mdoc
sum(leftLeaning(50000))
```

#info(title: [Trampolines in Libraries])[
Trampolining is a common technique in functional programming libraries.
We'll see it again in `Eval`, a type provided by Cats that we look at in the chapter on monads, and it is the basis of many implementations of `IO`.
]


#exercise[Trampolined Fold]

Convert the CPSed `fold` you wrote in the previous exercise to a trampolined version.

#solution[
The process to produce this code is very similar to `sum`.
We just identify all the different types of calls (which are the same as `sum`) and reify them.
The only wrinkle is that `Call` must now be generic, as `fold` can produce a value of any type `B`.

```scala mdoc:reset:silent
enum Tree[A] {
  case Leaf(value: A)
  case Node(left: Tree[A], right: Tree[A])

  def fold[B](leaf: A => B, node: (B, B) => B): B = {
    type Continuation = B => Call

    enum Call {
      case Loop(tree: Tree[A], k: Continuation)
      case Continue(value: B, k: Continuation)
      case Done(value: B)
    }

    def loop(tree: Tree[A], k: Continuation): Call =
      tree match {
        case Leaf(value) => Call.Continue(leaf(value), k)
        case Node(left, right) =>
          Call.Loop(
            left,
            l => Call.Loop(right, r => Call.Continue(node(l, r), k))
          )
      }

    def trampoline(next: Call): B =
      next match {
        case Call.Loop(tree, k)      => trampoline(loop(tree, k))
        case Call.Continue(value, k) => trampoline(k(value))
        case Call.Done(value)        => value
      }

    trampoline(loop(this, value => Call.Done(value)))
  }
}
```
]
