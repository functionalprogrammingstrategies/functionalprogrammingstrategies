#import "../stdlib.typ": info, warning, solution
== Conclusions
<sec:codata-interpreters:conclusions>

In this chapter we built a codata interpreter for terminal interaction.
Where a data interpreter reifies a program as an algebraic data type and runs it with a structural recursion,
a codata interpreter represents a program by what it can do.
In our terminal DSL a program is a function, wrapped in the state monad,
and the single thing we can do with a program is run it.

Representing programs with Scala's own functions has advantages.
We get the whole of Scala for free, so we can mix in arbitrary Scala code such as calls to `map`,
and adding new operations is as easy as defining a new method.
The cost is the other side of the data and codata duality:
we are stuck with a single interpretation.
We cannot, for example, serialize a program or trace its effect on the terminal
without changing all our existing code.
We'll see how to overcome this limitation in @sec:tagless-final.
