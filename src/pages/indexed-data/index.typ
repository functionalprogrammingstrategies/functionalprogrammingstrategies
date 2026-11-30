#import "../stdlib.typ": info, warning, solution, chapter
#chapter[Indexed Data]
<sec:indexed-data>


In this chapter we look at *indexed types*, and in particular indexed data. An indexed type is a type constructor, so a type like `F[_]`, along with a set of types that can fill in the constructor's type parameters. Let's say this set of types is `Int`, `String`, and `Option[Double]`. Then, for a type constructor `F` we can construct an indexed type from the set `F[Int]`, `F[String]`, and `F[Option[Double]]`.
The types `Int`, `String`, and `Option[Double]` act as indices into the set
`F[Int]`, `F[String]`, and `F[Option[Double]]`, hence the name.
The type constructor `F` can be either data or codata.

The description above is very abstract, and doesn't help us understand how indexed types are useful. We'll see a lot of details and examples in this chapter, but let's start with a more useful high-level overview. We can think of indexed types as working with proofs that a type parameter is equal to a particular element from the set of indices. Indexed _data_ provides this evidence when we destructure it. Remember the definition of algebras we gave in @sec:interpreters:reification, where we said an algebra consists of three different kinds of methods: constructors, combinators, and interpreters. Indexed data restricts the types produced by interpreters, enabling us to create type-safe interpreters that guarantee they only encounter particular states when they run. These constraints are represented using type parameters.

Indexed data are more usually known as *generalized algebraic data types*. Indexed data can make use of what is known as *phantom types*. Indeed, an early name for indexed data was *first-class phantom types*. So we'll start with phantom types, then look at indexed data, and finish with a case study using indexed data to match HTTP requests.

As you might expect, indexed data has a dual, indexed codata, which _requires_ evidence when we call methods. We'll look at indexed codata in @sec:indexed-codata, after we've seen how to build interpreters with codata.
