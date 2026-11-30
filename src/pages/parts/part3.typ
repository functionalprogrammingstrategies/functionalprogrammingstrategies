#import "../stdlib.typ": part

#part[Interpreters] <sec:part:interpreters>

The interpreter strategy is perhaps the most important in all of functional programming.
Its central idea is to separate description from action:
a program describes what we want to do,
and an interpreter carries out that description.
This separation is what allows us to keep composition and reasoning
while still working with effects.
// TODO: depends on the IO section in monads/io.typ (currently a stub)
In the previous part we used `IO` without asking how it works.
In this part we'll see that `IO` is an interpreter,
and learn how to build our own.

We start in @sec:interpreters with the simplest implementation strategy:
reify the program as an algebraic data type,
and implement the interpreter as a structural recursion over it.
We then make our interpreter stack safe
using the techniques from @sec:recursion.

The next chapters follow the duality between data and codata from @sec:part:foundations.
// TODO: depends on the HTTP request matching case study in indexed-data/path.typ (currently a stub)
In @sec:indexed-data we use indexed data to give our interpreters more precise types,
with a case study on matching HTTP requests.
In @sec:codata-interpreters we see that interpreters can be built from codata as well as data.
// TODO: depends on the HTTP response builder case study (not yet written)
@sec:indexed-codata applies indexing to codata,
restricting which methods we can call and when,
and uses it to build HTTP responses,
the dual of the request matching we saw with indexed data.
Tagless final (@sec:tagless-final) builds on codata interpreters
by abstracting over the effects an interpreter uses.

The following two chapters look at interpreters from different angles.
In @sec:di we see that interpreters are a form of dependency injection,
where the dependencies are provided at a later stage.
In @sec:cap we widen our idea of context,
first introduced in @sec:type-classes,
to the capabilities a program needs to carry out effects.
Then in @sec:adt-optimization we turn to performance,
revisiting the regular expression interpreter
and transforming interpreters into compilers and virtual machines.

The part, and the book, ends with two case studies,
reactive programming with streams (@sec:case-study:reactive)
and incremental computing (@sec:case-study:incremental).
These bring together strategies from across the whole book:
data and codata, duality, composition, and, of course, interpreters.
