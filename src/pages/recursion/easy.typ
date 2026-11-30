#import "../stdlib.typ": info, warning
== When Tail Recursion is Easy
<sec:recursion:easy>

Doing a full CPS conversion and trampoline can be quite involved. Some methods can be made tail recursive without so large a change.
Remember the two versions of sum for `MyList` we looked at earlier?

```scala mdoc:silent
enum MyList[A] {
  case Empty()
  case Pair(head: A, tail: MyList[A])
}

def isntTailRecursive(list: MyList[Int]): Int =
  list match {
    case MyList.Empty()          => 0
    case MyList.Pair(head, tail) => head + isntTailRecursive(tail)
  }

def isTailRecursive(list: MyList[Int]): Int = {
  def loop(list: MyList[Int], accum: Int): Int =
    list match {
      case MyList.Empty()          => accum
      case MyList.Pair(head, tail) => loop(tail, accum + head)
    }

  loop(list, 0)
}
```

The tail recursive version doesn't seem to involve the complexity of CPS. How can we relate this to what we've just learned, and when can we avoid the work of CPS and trampolining?

Let's use substitution to show how the stack is used by each method, for a small list.
To keep things short we'll write `Pair` and `Empty` without the `MyList` prefix.

```scala
isntTailRecursive(Pair(1, Pair(2, Empty())))
// expands to
(1 + isntTailRecursive(Pair(2, Empty())))
// expands to
(1 + (2 + isntTailRecursive(Empty())))
// expands to
(1 + (2 + (0)))
// expands to
3
```

Here each set of brackets indicates a new method call and hence a stack frame allocation.

Now let's do the same for `isTailRecursive`.

```scala
isTailRecursive(Pair(1, Pair(2, Empty())))
// expands to
(loop(Pair(1, Pair(2, Empty())), 0))
// expands to
(loop(Pair(2, Empty()), 0 + 1))
// call to loop is a tail call, so no stack frame is allocated
// expands to
(loop(Empty(), (0 + 1) + 2))
// call to loop is a tail call, so no stack frame is allocated
// expands to
((0 + 1) + 2)
// expands to
3
```

The non-tail recursive method computes the result `(1 + (2 + 0))`.
If we look closely, we'll see that the tail recursive version computes `((0 + 1) + 2)`, which brackets the additions the other way around.
This works because addition is associative, meaning `(a + b) + c == a + (b + c)`.
It also relies on `0` being an identity for addition, meaning `0 + a == a == a + 0`, which lets us move the `0` from the end of the computation to the start.
This is our first criterion for using the "easy" method for converting to a tail recursive form: the operation that accumulates results must be associative and have an identity.
An associative operation with an identity is so useful that it has a name, a monoid, and it is the subject of @sec:monoids.

This doesn't explain, though, where the accumulator comes from.
We can answer this by relating the accumulator to the continuation.
Here's the CPS version of `isntTailRecursive`.

```scala
def cps(list: MyList[Int]): Int = {
  def loop(list: MyList[Int], k: Int => Int): Int =
    list match {
      case MyList.Empty()          => k(0)
      case MyList.Pair(head, tail) => loop(tail, r => k(head + r))
    }

  loop(list, identity)
}
```

Let's look at the continuations that this code builds.
After processing the first element, `1`, the continuation is `r => 1 + r`.
After processing the second element, `2`, it is `r => 1 + (2 + r)`.
In general, after processing elements `a1` to `an` the continuation is `r => a1 + (a2 + (... + (an + r)))`.
Associativity tells us this is the same as `r => (a1 + a2 + ... + an) + r`.
So the only thing a continuation needs to remember is a single number, the sum of the elements seen so far.
That number is the accumulator!
Instead of representing the continuation as a function we can represent it as data: the `Int` that it adds to its argument.
Calling the continuation `k(x)` becomes `accum + x`, and the identity continuation becomes `0`, the identity for addition.
In the base case `k(0)` becomes `accum + 0`, which is just `accum`.
Make these substitutions in `cps` and you'll get `isTailRecursive`.
Replacing a function with a data structure that represents it is called *defunctionalization*, and it is a form of reification.

This also tells us when we can't use the easy method.
In the `Tree` example, the continuation for the `left` subtree has to remember the `right` subtree that still has to be summed.
This isn't a single number that we can combine with an associative operation; it's a piece of work we still have to do.
If we defunctionalize these continuations we get a list of subtrees waiting to be processed.
This is an explicit stack, stored on the heap rather than the call stack.
We'll see this transformation again when we look at optimizing interpreters in @sec:adt-optimization.

So, in summary, if we are applying only a single associative operation with an identity to data we can use the easy method for writing a tail recursive method:

+ define a structurally recursive loop with an additional parameter that is the partial result or accumulator;
+ in the base cases return the accumulator; and
+ in the recursive cases update the accumulator and call the loop in tail position.

You might be wondering how we handle tree-shaped data with this technique. One consequence of an associative operation is that we can transform any sequence of operations into a list-shaped sequence. If, for example, we have a tree that suggests we should call operations in the order `(1 + 2) + (3 + 4)` (where I'm using `+` to indicate the operation) we can rewrite that to `(((1 + 2) + 3) + 4)` via associativity. So we can transform our tree into a list and then apply the recipe above. However, this doesn't come for free: the transformation itself requires CPS or an explicit stack.
