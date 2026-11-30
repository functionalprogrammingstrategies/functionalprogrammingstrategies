#import "../stdlib.typ": part, href

#part[Strategies for Composition] <sec:part:composition>

Composition, building larger things from smaller things,
is one of the two pillars of functional programming.
In this part of the book we look at a handful of abstractions,
drawn from abstract algebra and category theory,
that capture common patterns of composition.
That might sound intimidating,
but these abstractions are simple ideas, like "adding things together",
made abstract (and precise!) and given funny names.
They are useful in two ways.
They are practical tools for day-to-day programming,
solving problems that come up again and again.
They are also conceptual tools,
giving us a structure for thinking about problems
and a way to design interfaces and drive implementations.

We start in @sec:type-classes with the language mechanics we need:
contextual abstraction, and the type classes we build with it.
In the same chapter we introduce the #href("https://typelevel.org/cats")[Cats] library.
Cats provides implementations of the type classes we're interested in,
and so it saves a lot of time and typing to use it.

The rest of this part looks at abstractions in increasing order of power,
each of which captures a different shape of composition.
Monoids (@sec:monoids) combine values.
The CRDT case study (@sec:case-study:crdt) extends monoids to lattices,
and shows how algebraic laws can guide the design of a distributed system.
Functors (@sec:functors) transform values in a context.
Applicatives (@sec:applicatives) combine independent values in a context,
which we use to decode JSON.
Monads (@sec:monads) sequence computations where each step depends on the last.
The data validation case study (@sec:case-study:validation)
puts semigroups, applicatives, and monads to work together.
Foldable and traverse (@sec:foldable-traverse) abstract over iteration,
and the map-reduce case study (@sec:map-reduce),
which brings monoids and foldable together to build a parallel reduction,
finishes the part.

As we move up in power we can express more,
but we know less about a computation before we run it.
An applicative computation can be inspected before it runs;
a monadic one cannot.
This trade-off between what we can express and what we can know
is one we'll return to when we build interpreters in the next part.
