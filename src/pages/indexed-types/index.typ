#import "../stdlib.typ": info, warning, solution, chapter
#chapter[Indexed Codata]
<sec:indexed-codata>


In @sec:indexed-data we introduced indexed types, and looked at indexed data. Remember that we can think of indexed types as working with proofs that a type parameter is equal to a particular element from the set of indices. Indexed data provides this evidence when we destructure it. In this chapter we look at the dual, indexed _codata_, which requires this evidence when we call methods.

In terms of the algebras we have been building, indexed codata lets us restrict where constructors and combinators can be used. We can think of representing some state using a type parameter of a type `F`, and we can only call particular methods when we are in the correct state. Indexed codata is sometimes known as *typestate*. Like indexed data, it builds on phantom types, which we saw in @sec:indexed-data:phantom.

We'll start by seeing how to express these constraints in Scala, using the contextual abstraction features we met in @sec:type-classes. We'll then use indexed codata to enforce API protocols, which restrict the order in which methods can be called, and see how contextual abstraction lets us go beyond simple type equalities. Finally, we'll use indexed codata to build HTTP responses, the dual of the HTTP request matching we built with indexed data.
