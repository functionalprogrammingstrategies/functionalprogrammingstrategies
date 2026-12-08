#import "../stdlib.typ": part

#part[Foundations] <sec:part:foundations>

In this first part of the book we build the foundation for the rest of the book.
The common thread running through this part is two contrasting ways of representing concepts in a program: by what they are or by what they can do.

In @sec:types we discuss types.
We start with the most common view of types as an enumerable set of values,
which ties together representation and meaning.
This is the "what they are" view.
We'll see that we can instead think of a type as representing constraints,
which gives us the contrasting "what they can do" view.
We'll then introduce opaque types as the tool to decouple constraints from representation,
allowing us to focus on one of these approaches alone.
This is our first example of a duality, and the next two chapters explore it in depth.

In @sec:adt we look at algebraic data types, or just data for short.
Data is our main way of modelling concepts where we are concerned with what things are.
We'll see that data gives us an expressive modelling language,
and additionally comes with strategies for implementing transformations on the data.

We turn to codata in @sec:codata, which is the opposite, or dual, of data.
Codata gives us a way to model things by what they can do,
and also can model things that are unbounded, such as infinite sets or processes that never end.
We'll see that the strategies we developed for transforming data can also be applied to codata,
and we'll explore the relationship between data and codata, illustrating the duality between them.

The final chapter of this part, @sec:recursion, is about control flow.
Structural recursion, our main tool for working with data, has a hidden problem:
it isn't stack safe.
Solving this problem leads us to continuations,
which turn "what happens next" into a value we can manipulate.
This idea goes well beyond stack safety.
We'll meet it again when we look at, for example, monads, interpreters, and streams.

Most of the strategies in this part describe code artifacts.
For example, we can label part of code as data or as codata.
We'll also see strategies that help us write code but don't
necessarily end up directly reflected in it, such as following the types,
and converting code to continuation-passing style.
