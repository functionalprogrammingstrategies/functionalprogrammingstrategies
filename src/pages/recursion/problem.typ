#import "../stdlib.typ": info
== The Problem of Stack Safety
<sec:recursion:problem>

Let's start by seeing the problem.
Here's `MyList` from @sec:adt:structural, along with a structural recursion that sums the elements of a `MyList[Int]`.

```scala mdoc:silent
enum MyList[A] {
  case Empty()
  case Pair(head: A, tail: MyList[A])
}

def sum(list: MyList[Int]): Int =
  list match {
    case MyList.Empty()          => 0
    case MyList.Pair(head, tail) => head + sum(tail)
  }
```

We need some lists to test with.
Here's a method that constructs a list containing the numbers from 1 to `n`.
We'll see shortly why it's written in this slightly unusual way.
For now just note that it does not have the problem we're about to see.

```scala mdoc:silent
def range(n: Int): MyList[Int] = {
  def loop(n: Int, accum: MyList[Int]): MyList[Int] =
    if n == 0 then accum
    else loop(n - 1, MyList.Pair(n, accum))

  loop(n, MyList.Empty())
}
```

Summing a short list works as we expect.

```scala mdoc
sum(range(4))
```

However, if we make the list very long the method fails with a stack overflow.

```scala
sum(range(50000))
// java.lang.StackOverflowError
```

Each element of the list causes a call to `sum` that cannot return until the rest of the list has been summed.
For a list of 50000 elements we need 50000 stack frames at the same time, which is more than the stack can hold.

The same problem occurs with trees, but in a slightly different form.
Here's the `Tree` we defined in @sec:adt:structural, and a method to sum a `Tree[Int]`.

```scala mdoc:reset:silent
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

The number of stack frames we need at any one time is determined by the *depth* of the tree, the length of the longest path from the root to a leaf, not by the number of elements it holds.
A balanced tree with a million elements has a depth of about twenty, so we are very unlikely to run out of stack space.
However nothing forces a tree to be balanced.
Here's a method that builds a tree where every right child is a `Leaf`.

```scala mdoc:silent
def leftLeaning(n: Int): Tree[Int] = {
  def loop(n: Int, accum: Tree[Int]): Tree[Int] =
    if n == 0 then accum
    else loop(n - 1, Tree.Node(accum, Tree.Leaf(n)))

  loop(n, Tree.Leaf(0))
}
```

This tree is really a list in disguise, and it overflows the stack in just the same way.

```scala mdoc
sum(leftLeaning(4))
```

```scala
sum(leftLeaning(50000))
// java.lang.StackOverflowError
```

So the problem is general: any structural recursion over sufficiently deep data will overflow the stack.
Structural corecursion over codata, such as the `LazyList` we saw in @sec:codata-structural, usually doesn't have this problem because it produces its output incrementally.
However the consumer of that output is usually a structural recursion, and so it may still have to worry about stack usage.

All is not lost.
We can rewrite any structural recursion so it consumes a fixed amount of stack space, and therefore handles input that is as large as we like.
The rest of this chapter shows how.
