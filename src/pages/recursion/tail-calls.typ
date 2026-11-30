#import "../stdlib.typ": info, href
== Tail Calls and Tail Position
<sec:recursion:tail>

Our starting point is *tail calls*. A tail call is a method call that does not take any additional stack space. Only method calls that are in *tail position* are candidates to be turned into tail calls. Even then, runtime limitations mean that not all calls in tail position will be converted to tail calls.

A method call in tail position is a call that immediately returns the value returned by the call.
Let's see an example.
Below are two versions of a method to sum the elements of a `MyList[Int]`.
The first is the structural recursion from the previous section.
The second uses an additional parameter, called an accumulator, to hold the sum of the elements seen so far.

```scala mdoc:invisible
enum MyList[A] {
  case Empty()
  case Pair(head: A, tail: MyList[A])
}

def range(n: Int): MyList[Int] = {
  def loop(n: Int, accum: MyList[Int]): MyList[Int] =
    if n == 0 then accum
    else loop(n - 1, MyList.Pair(n, accum))

  loop(n, MyList.Empty())
}
```

```scala mdoc:silent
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

The method call to `isntTailRecursive` in

```scala
case MyList.Pair(head, tail) => head + isntTailRecursive(tail)
```

is not in tail position, because the value returned by the call is then used in the addition.
However, the call to `loop` in

```scala
case MyList.Pair(head, tail) => loop(tail, accum + head)
```

is in tail position because the value returned by the call to `loop` is itself immediately returned.
Similarly, the call to `loop` in

```scala
loop(list, 0)
```

is also in tail position.

A method call in tail position is a candidate to be turned into a tail call. Limitations of Scala's runtimes mean that not all calls in tail position can be made tail calls. Currently, only calls from a method to itself that are also in tail position will be converted to tail calls. This means

```scala
case MyList.Pair(head, tail) => loop(tail, accum + head)
```

is converted to a tail call, because `loop` is calling itself. However, the call

```scala
loop(list, 0)
```

is not converted to a tail call, because the call is from `isTailRecursive` to `loop`.
This will not cause issues with stack consumption, however, because this call only happens once.

#info(title: [Runtimes and Tail Calls])[
Scala supports three different platforms: the JVM, Javascript via Scala.js, and native code via Scala Native. Each platform provides what is known as a runtime, which is code that supports our Scala code when it is running. The garbage collector, for example, is part of the runtime.

At the time of writing none of Scala's runtimes support full tail calls. However, there is reason to think this may change in the future. #href("https://wiki.openjdk.org/display/loom/Main")[Project Loom] should eventually add support for tail calls to the JVM. Scala Native is likely to support tail calls soon, as part of other work to implement continuations. Tail calls have been part of the Javascript specification for a long time, but remain unimplemented by the majority of Javascript runtimes. However, WebAssembly does support tail calls and will probably replace compiling Scala to Javascript in the medium term.
]

We can ask the Scala compiler to check that all self calls are in tail position by adding the `@tailrec` annotation to a method.
The code will fail to compile if any calls from the method to itself are not in tail position.

```scala mdoc:fail
import scala.annotation.tailrec

@tailrec
def isntTailRecursive(list: MyList[Int]): Int =
  list match {
    case MyList.Empty()          => 0
    case MyList.Pair(head, tail) => head + isntTailRecursive(tail)
  }
```

We can check the tail recursive version is truly tail recursive by passing it a very large input.
The non-tail recursive version crashes.

```scala
isntTailRecursive(range(50000))
// java.lang.StackOverflowError
```

The tail recursive version runs just fine.

```scala mdoc
isTailRecursive(range(50000))
```

This is the same technique we used to write `range` and `leftLeaning` in the previous section, and it's the same as `foldLeft`, the tail recursive fold we saw in @sec:adt:structural.
It works well for summing a list, but it's not obvious how to apply it to summing a tree, where there are two recursive calls and only one of them can be in tail position.
We need a more general technique.
