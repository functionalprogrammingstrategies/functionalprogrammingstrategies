== Implementing Caching

In the previous section we implemented a very basic approach to incremental computing,
and saw that we could make it much more efficient by implementing caching: trading space for time.
In this section we'll do just that, moving through three different implementations:
we'll start with caching in a pull-based model, then switch to push-based evaluation,
before finally combining the two in a push-pull model that gives the best of both worlds.


=== Lazy Caching


Effects. Something needs to run every time a dependency changes, not just when
it is needed. Eager counterpart to lazy signals.

Codata and context. Codata we can represent dependencies as thunks. Don't need
to build an elaborate reification. Cannot explicitly walk the expression tree,
so must pass around context.
