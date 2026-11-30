#import "../stdlib.typ": info, warning, solution, chapter, href
#chapter[Semigroupal and Applicative] <sec:applicatives>


In @sec:functors we saw how functors let us
transform a value in a context using `map`.
However, `map` only works with one value at a time.
Often we have several values, each in its own context,
that we want to combine.

For example, suppose we have two optional values
and we want to add them together.
`map` alone isn't enough.
If we try, we end up with one context nested inside another.

```scala mdoc
val a: Option[Int] = Some(1)
val b: Option[Int] = Some(2)

a.map(x => b.map(y => x + y))
```

What we want is an `Option[Int]` that contains the sum
if both values are present, and is `None` otherwise.

Notice that `a` and `b` are _independent_:
neither depends on the other.
This turns out to be an important property.
Consider some more examples:

- When we validate a form,
  each field can usually be checked independently of the others.
  Because the checks are independent we can run all of them,
  and report _all_ the errors to the user
  rather than stopping at the first.

- If we have several long-running tasks, such as `Futures`,
  that don't depend on one another,
  it makes sense to run them concurrently.

In both cases we want to combine several values in a context,
and in both cases independence gives us freedom in how we do it.
In this chapter we will look at two type classes
that capture this pattern:

  - `Semigroupal` encompasses
    the notion of composing pairs of contexts.
    Cats provides syntax
    that makes use of `Semigroupal` and `Functor`
    to allow users to apply functions with multiple arguments
    to values in contexts.

  - `Applicative` extends `Semigroupal` and `Functor`.
    It provides a way of applying functions to parameters within a context,
    and a method, `pure`, that puts a value into a context.

We'll also meet `Validated`,
a data type that uses `Semigroupal` to accumulate errors,
which is exactly what we need for form validation.

In @sec:monads we'll meet monads,
which handle the case where values are _not_ independent,
and each step of a computation depends on the result of the previous one.
That extra power comes at a cost:
as we'll see, with monads we lose the freedom that independence gives us.

Applicatives are often formulated in terms of function application,
instead of the semigroupal formulation that is emphasised in Cats.
This alternative formulation provides a link to much of the published research,
and to other languages such as Haskell.
We'll take a look at this formulation towards the end of the chapter.
