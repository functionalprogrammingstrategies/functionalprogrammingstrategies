#import "../stdlib.typ": part

#part[Foundations] <sec:part:foundations>

In this first part of the book we're building the foundational strategies on
which the rest of the book will build and elaborate.
In @sec:types we discuss the role of types as representing constraints,
and see how we can separate representation and operations.
This gives us two ways to define a type: by what it is, or by what it can do.
This is our first example of a duality, and the next two chapters explore it in depth.
In @sec:adt we look at algebraic data types.
Algebraic data types are our main way of modelling data, where we are concerned with what things are.
We turn to codata in @sec:codata, which is the opposite, or dual, of algebraic data.
Codata gives us a way to model things by what they can do.
Data and codata, and the relationship between them, will appear again and again throughout the book.

The final chapter of this part, @sec:recursion, is about control flow.
Structural recursion, our main tool for working with data, has a hidden problem:
it isn't stack safe.
Solving this problem leads us to continuations,
which turn "what happens next" into a value we can manipulate.
This idea goes well beyond stack safety.
We'll meet it again when we look at monads, interpreters, and streams.

Most of the strategies in this part describe code artifacts.
For example, we can label part of code as an algebraic data type or as codata.
We'll also see strategies that help us write code but don't
necessarily end up directly reflected in it, such as following the types,
and converting code to continuation-passing style.
