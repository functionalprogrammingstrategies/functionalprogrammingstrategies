#import "../stdlib.typ": info, warning, solution, chapter
#chapter[Tagless Final Interpreters] <sec:tagless-final>

In @sec:codata-interpreters we built a codata interpreter for terminal interaction,
and saw that its extensibility is limited, a problem we first encountered in @sec:codata:extensibility.
In this chapter we'll address this problem.
Along the way we will build an interpreter for user interfaces.

Solving the problem of extensibility, otherwise known as the *expression problem*, will lead us to tagless final. 
In the context of interpreters, solving the expression problem means allowing extensibility of both the programs we write and the interpreters that run them.
We'll start with the standard encoding of tagless final in Scala, and see that it is a bit painful to use in practice.
We'll then develop an alternative encoding that is easier to use. 
Solving the expression problem allows for very expressive code but it adds complexity, so we'll finish by talking about when tagless final is appropriate and when it's best to use a different strategy.
