#import "../stdlib.typ": chapter, info
#chapter[Recursion, Control Flow, and Continuations] <sec:recursion>

Structural recursion is one of our most important strategies, but as we have written it, it uses the stack. This is not often a problem, but particularly deep recursions can lead to the stack running out of space. A solution is to write a *tail recursive* program. A tail recursive program does not need to use any stack space, and so is sometimes known as *stack safe*. Any program can be turned into a tail recursive version, which does not use the stack and therefore cannot run out of stack space.

#info(title: [The Call Stack])[
Method and function calls are usually implemented using an area of memory known as the call stack, or just the stack for short.
Every method or function call uses a small amount of memory on the stack, called a stack frame.
When the method or function returns, this memory is freed and becomes available for future calls to use.

A large number of method calls, without corresponding returns, can require more stack frames than the stack can accommodate. When there is no more memory available on the stack we say we have overflowed the stack. In Scala a `StackOverflowError` is raised when this happens.
]

In this chapter we will discuss tail recursion, converting programs to tail recursive form, and limitations and workarounds for Scala's runtimes.
Along the way we'll meet *continuations*, which represent "what happens next" in a program.
Making continuations into values we can manipulate is a powerful idea that goes well beyond stack safety.
We'll return to it in the chapter on monads, when we build interpreters, and in the streaming case study.
