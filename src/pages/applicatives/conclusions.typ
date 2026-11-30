#import "../stdlib.typ": info, warning, solution, narrative-cite
== Conclusions


In this chapter we looked at semigroupals and applicatives,
which let us combine independent values in a context.
These type classes provide a generic mechanism
to combine values and apply functions within a context,
from which we can fashion a variety of other combinators.

`Semigroupal` and `Applicative` are
most commonly used as a means of
combining independent values such as
the results of validation rules.
In @sec:monads we'll look at monads,
which handle dependent computations,
and see the `Parallel` type class,
which allows us to switch between a monad and
an alternative applicative (or semigroupal) semantics.

Applicative and semigroupal are both introduced in
#narrative-cite(<mcbride08:applicative>)#footnote[Semigroupal is referred to as "monoidal" in the paper.].
