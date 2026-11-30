#import "../stdlib.typ": narrative-cite, href
== Conclusions
<sec:recursion:conclusions>

In this chapter we've seen that structural recursion, as we usually write it, is not stack safe.
The stack consumption of a structural recursion is determined by the depth of the data it processes, so a long list, or a tree that is badly unbalanced, will overflow the stack.

We introduced tail calls, which don't consume stack space, and tail position, which is where a call must be to be made a tail call.
We reified continuations as functions, and saw that we can convert any program into continuation-passing style which has every method call in tail position.
Due to Scala runtime limitations not all calls in tail position can be converted to tail calls, so we reified calls and returns into data structures used by a recursive loop called a trampoline.
Finally we saw that in the easy case, a single associative operation with an identity, the continuation can be defunctionalized into a simple accumulator.
Underlying all these strategies is the concept of duality. We have seen a duality between functions and data, which we utilize in reification and defunctionalization, and a duality between calling functions and returning data, which we use in continuations and trampolines.

Stack-safe code is important in many situations, but it is harder to read than the basic structural recursion.
In some contexts a basic structural recursion may be just fine.
It's unlikely to run out of stack space when processing a balanced tree, as the depth of such a tree grows logarithmically with the number of elements.
Only extremely large trees will have sufficient depth that stack safety becomes relevant.
Lists, and data that is effectively list-shaped, are a different matter, and here stack safety is more important.
There may still be other constraints that allow a simpler implementation.
For example, if we know our code will only be used in situations where inputs are guaranteed to be small.
As always, only use coding techniques where they make sense.

These ideas are classics in programming language theory.
#narrative-cite(<reynolds72:definitional>) details defunctionalization, a limited form of reification and continuation-passing style. (If you want to read this paper, I suggest the #href("https://homepages.inf.ed.ac.uk/wadler/papers/papers-we-love/reynolds-definitional-interpreters-1998.pdf")[re-typeset version from 1998], which is much more readable than the original typewriter version.)
These ideas are expanded on in #narrative-cite(<danvy01:defunctionalization>).
#narrative-cite(<gibbons22:cps>) is a very readable and elegant paper that highlights the importance of associativity in these transformations.

The connection between continuations and duality goes much deeper than we have been able to show here.
#narrative-cite(<curien00:duality>) and #narrative-cite(<wadler03:dual>) show that call-by-value and call-by-name evaluation are dual to one another, a duality that only becomes visible once continuations are made explicit.
#narrative-cite(<appel92:cwc>) describes how to build a compiler around continuation-passing style.
Finally, #narrative-cite(<meijer12:mouse>) explores the duality between producers and consumers, in the form of pull-based and push-based collections, which we'll meet again in the streaming case study.
