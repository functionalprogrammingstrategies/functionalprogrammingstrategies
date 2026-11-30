#import "../stdlib.typ": narrative-cite, href
== Conclusions


In this chapter we took a first look at type classes.
We saw the components that make up a type class:

- A `trait`, which is the type class

- Type class instances, which are given instances.

- Type class usage, which uses using clauses.

We saw that type classes can be composed from components using type class composition.
This is one form of metaprogramming in Scala, 
where we can get the compiler to do work for us based on our program's types.

We can view type classes as marrying codata with tools to select and compose implementations based on type. 
We can also view type classes as shifting implementation from the definition site to the call site.
Finally, can see type classes as a mechanism for ad-hoc polymorphism, allowing us to define common functionality for otherwise unrelated types.

We also introduced Cats, and saw the general patterns in Cats type classes:

 - The type classes themselves are generic traits
   in the `cats` package.

 - Each type class has a companion object with,
   an `apply` method for materializing instances,
   one or more construction methods for creating instances,
   and a collection of other relevant helper methods.

 - Many type classes have extension methods
   provided via the `cats.syntax` package.

Type classes were first described in #narrative-cite(<stefan88:overloading>) and #narrative-cite(<wadler89:adhoc>). #narrative-cite(<oliveira10:type-classes>) details the encoding of type classes in Scala 2, and compares Scala's and Haskell's approach to type classes. Note that type classes are not restricted to Haskell and Scala. For examples, Rust's traits are essentially type classes.

As we have seen, Scala's support for type classes is based on implicit parameters (known as using clauses in Scala 3). Implicit parameters @lewis00:implicit were motivated by a desire to decompose type classes into smaller orthogonal language features, but they have been shown to be useful for other tasks. #narrative-cite(<krikava19:implicits>) surveys different uses of implicits in Scala. There is a particularly mind-bending example in #narrative-cite(<oliveira10:generic>). We'll see some of these different uses in later chapters.

Scala 3 has a few language features related to contextual abstraction that we haven't mentioned in this chapter. Context functions @odersky17:implicit allow functions to have using clauses. They are something the community is still exploring, and well defined use cases only beginning to emerge. #href("https://docs.scala-lang.org/scala3/reference/contextual/derivation.html")[Type class derivation] allows us to write code that generates type classes instances. Although this is extremely useful I think it's conceptually quite simple and doesn't warrant space in this book.

In the remaining chapters of @sec:part:composition
we will look at several broad and powerful type classes---`Semigroup`,
`Monoid`, `Functor`, `Semigroupal`, `Applicative`, `Monad`, `Traverse`, and more.
In each case we will learn what functionality the type class provides,
the formal rules it follows, and how it is implemented in Cats.
Many of these type classes are more abstract than `Show` or `Eq`.
While this makes them harder to learn,
it makes them far more useful for solving general problems in our code.
