#import "../stdlib.typ": narrative-cite, href
== Conclusions


In this chapter we've discussed why we might want to build interpreters, and seen techniques for building them.
To recap, the core of the interpreter strategy is a separation between description and action.
The description is the program, and the interpreter is the action that carries out the program. 
This separation is allows for composition of programs, and managing effects by delaying them till the time the program is run.
We sometimes call this structure an algebra, with constructs and combinators defining programs and destructors defining interpreters.
Although the name of the strategy focuses on the interpreter, the design of the program is just as important as it is the user interface through which the programmer interacts with the system.

Our starting implementation strategy is reification of the algebra's constructors and compositional methods as an algebraic data type. The interpreter is then a structural recursion over this ADT.
We saw that the straightforward implementation is not stack-safe, and applied the continuation-passing style and trampolining techniques from @sec:recursion to fix this.
Stack safety is particularly important for interpreters, as stack consumption is often determined not by the size of the program but by the size of the input it processes.
In the regular expression example a tiny regular expression can match an arbitrarily long input.
However, as always, only use these techniques where they make sense. A stack-safe interpreter is harder to read than the basic structural recursion, and in some contexts, such as when inputs are guaranteed to be small, the basic interpreter may be just fine.

Reification is a classic idea in programming language theory. See the conclusions of @sec:recursion for pointers to the literature on reification, defunctionalization, and continuation-passing style.
