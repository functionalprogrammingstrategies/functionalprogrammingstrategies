#import "../stdlib.typ": info, warning, solution, narrative-cite
== Apply and Applicative


Semigroupals aren't mentioned frequently
in the wider functional programming literature.
They provide a subset of the functionality of a related type class
called an *applicative functor* ("applicative" for short).

Cats models applicatives using two type classes.
The first, `cats.Apply`,
extends `Semigroupal` and `Functor`
and adds an `ap` method that applies a parameter
to a function within a context.
The second, `cats.Applicative`,
extends `Apply` and adds the `pure` method.
Here's a simplified definition in code:

```scala
trait Apply[F[_]] extends Semigroupal[F] with Functor[F] {
  def ap[A, B](ff: F[A => B])(fa: F[A]): F[B]

  def product[A, B](fa: F[A], fb: F[B]): F[(A, B)] =
    ap(map(fa)(a => (b: B) => (a, b)))(fb)
}

trait Applicative[F[_]] extends Apply[F] {
  def pure[A](a: A): F[A]
}
```

Breaking this down, the `ap` method applies a parameter `fa`
to a function `ff` within a context `F[_]`.
The `product` method from `Semigroupal`
is defined in terms of `ap` and `map`.

Don't worry too much about the implementation of `product`---it's
difficult to read and the details aren't particuarly important.
The main point is that there is a tight relationship
between `product`, `ap`, and `map`
that allows any one of them to be defined
in terms of the other two.

`Applicative` also introduces the `pure` method.
It constructs a new applicative instance from an unwrapped value.
We'll see `pure` again when we look at monads.
In this sense, `Applicative` is related to `Apply`
as `Monoid` is related to `Semigroup`.

`Applicative` is one of a family of type classes
that concern themselves with combining computations in different ways.
In @sec:monads we'll meet `Monad`, which extends `Applicative`,
and then step back to look at the whole family.
