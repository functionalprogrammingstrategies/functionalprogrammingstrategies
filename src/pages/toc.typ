// Intro
#include  "intro/index.typ"
#include  "intro/three-levels.typ"
#include  "intro/what-is-fp.typ"

// Part 1: Foundations
#include  "parts/part1.typ"
// Types
#include  "types/index.typ"
#include  "types/views.typ"
#include  "types/constraints.typ"
#include  "types/opaque.typ"
#include  "types/conclusions.typ"
// ADTs
#include  "adt/index.typ"
#include  "adt/scala.typ"
#include  "adt/structural-recursion.typ"
#include  "adt/structural-corecursion.typ"
// "adt/applications.typ"
#include  "adt/algebra.typ"
#include  "adt/conclusions.typ"
// Objects as Codata
#include  "codata/index.typ"
// "codata/examples.typ"
#include  "codata/codata.typ"
#include  "codata/scala.typ"
#include  "codata/structural.typ"
#include  "codata/data-codata.typ"
#include  "codata/extensibility.typ"
#include  "codata/exercise.typ"
#include  "codata/conclusions.typ"
// Recursion, Control Flow, and Continuations
#include  "recursion/index.typ"
#include  "recursion/problem.typ"
#include  "recursion/tail-calls.typ"
#include  "recursion/cps.typ"
#include  "recursion/trampolining.typ"
#include  "recursion/easy.typ"
// "recursion/control-flow.typ"               // TODO, optional: virtual threads, generators, backtracking
#include  "recursion/conclusions.typ"

// Part 2: Strategies for Composition
#include  "parts/part2.typ"
// Contextual Abstraction
#include  "type-classes/index.typ"
#include  "type-classes/given.typ"               // TODO: coherence / priority / orphans: expand here, or new section?
#include  "type-classes/anatomy.typ"
#include  "type-classes/composition.typ"
#include  "type-classes/what.typ"                // TODO: type classes as codata, extensibility callback
#include  "type-classes/display.typ"
#include  "type-classes/using-cats.typ"
#include  "type-classes/eq.typ"
#include  "type-classes/instance-selection.typ"  // Type Classes and Variance
#include  "type-classes/conclusions.typ"
// Monoid
#include  "monoids/index.typ"
#include  "monoids/cats.typ"
#include  "monoids/applications.typ"
#include  "monoids/conclusions.typ"
// Case Study: Compositional CRDTs
#include  "case-studies/crdt/index.typ"          // TODO: rewrite using compositional CRDTs paper
#include  "case-studies/crdt/eventual-consistency.typ"
#include  "case-studies/crdt/g-counter.typ"
#include  "case-studies/crdt/generalisation.typ"
#include  "case-studies/crdt/abstraction.typ"
#include  "case-studies/crdt/conclusions.typ"
// Functor
#include  "functors/index.typ"
#include  "functors/cats.typ"
#include  "functors/contravariant-invariant.typ"
#include  "functors/contravariant-invariant-cats.typ"
#include  "functors/partial-unification.typ"
#include  "functors/conclusions.typ"
// Applicative
#include  "applicatives/index.typ"
#include  "applicatives/semigroupal.typ"
#include  "applicatives/validated.typ"
#include  "applicatives/applicative.typ"
#include  "applicatives/json.typ"                // TODO: case study, JSON decoding with simdjson-java (products)
#include  "applicatives/conclusions.typ"
// Monad
#include  "monads/index.typ"
#include  "monads/cats.typ"
#include  "monads/id.typ"
#include  "monads/either.typ"
#include  "monads/monad-error.typ"               // DECISION: absorb case-studies/error-handling/index.typ, or cut it
#include  "monads/semigroupal.typ"
#include  "monads/parallel.typ"
#include  "monads/hierarchy.typ"
#include  "monads/eval.typ"                      // TODO: Eval is a trampoline
#include  "monads/writer.typ"
#include  "monads/reader.typ"
#include  "monads/state.typ"
#include  "monads/continuations.typ"             // TODO: continuation monad
#include  "monads/json.typ"                      // TODO: JSON decoding continued, sums with flatMap
#include  "monads/selective.typ"                 // TODO: selective functor, motivated by sum decoding
#include  "monads/io.typ"                        // TODO: using IO as a monad
#include  "monads/custom-instances.typ"
#include  "monads/conclusions.typ"
// Case Study: Data Validation
#include  "case-studies/validation/index.typ"
#include  "case-studies/validation/sketch.typ"
#include  "case-studies/validation/check.typ"
#include  "case-studies/validation/map.typ"
#include  "case-studies/validation/kleisli.typ"
#include  "case-studies/validation/conclusions.typ"
// Foldable and Traverse
#include  "foldable-traverse/index.typ"
#include  "foldable-traverse/foldable.typ"
#include  "foldable-traverse/foldable-cats.typ"
#include  "foldable-traverse/traverse.typ"        // TODO: traverse over IO
#include  "foldable-traverse/traverse-cats.typ"
#include  "foldable-traverse/conclusions.typ"
// Case Study: Map-Reduce
#include  "case-studies/map-reduce/index.typ"

// Part 3: Interpreters
#include  "parts/part3.typ"
// Interpreters and Reification
#include  "adt-interpreters/index.typ"           // TODO: open with "how does IO work?"
#include  "adt-interpreters/regexp.typ"
#include  "adt-interpreters/reification.typ"
#include  "adt-interpreters/stack-safety.typ"
#include  "adt-interpreters/conclusions.typ"
// Indexed Data
#include  "indexed-data/index.typ"
#include  "indexed-data/phantom-type.typ"
#include  "indexed-data/data.typ"
#include  "indexed-data/path.typ"                // TODO: case study, HTTP route matching with Path
#include  "indexed-data/conclusions.typ"
// Codata Interpreters
#include  "codata-interpreters/index.typ"
#include  "codata-interpreters/terminal.typ"
#include  "codata-interpreters/conclusions.typ"
// Indexed Codata
#include  "indexed-types/index.typ"
#include  "indexed-types/codata.typ"
#include  "indexed-types/response.typ"           // TODO: case study, HTTP response builder
#include  "indexed-types/conclusions.typ"
// Tagless Final
#include  "tagless-final/index.typ"
#include  "tagless-final/testing.typ"            // TODO: update to cats.syntax.all.* imports (conventions)
#include  "tagless-final/tagless-final.typ"
#include  "tagless-final/aui.typ"
#include  "tagless-final/tagless-final-dx.typ"
#include  "tagless-final/conclusions.typ"
// Dependency Injection
#include  "di/index.typ"
#include  "di/requiring.typ"                     // TODO: Reader already introduced in Monads; trim repetition
#include  "di/providing.typ"
#include  "di/bundling.typ"
#include  "di/interpreters.typ"
#include  "di/conclusions.typ"
// Capability-passing
#include  "cap/index.typ"
#include  "cap/capabilities.typ"
#include  "cap/ui.typ"
#include  "cap/ui-cap.typ"
#include  "cap/lessons.typ"
#include  "cap/cc.typ"
#include  "cap/cont.typ"
#include  "cap/relation.typ"
#include  "cap/conclusions.typ"
// Interpreter optimization
#include  "adt-optimization/index.typ"
#include  "adt-optimization/algebra.typ"
#include  "adt-optimization/stack-reify.typ"
#include  "adt-optimization/stack-machine.typ"
// "adt-optimization/effects.typ"
#include  "adt-optimization/conclusions.typ"
// Case Study: Streams
#include  "case-studies/stream/index.typ"
#include  "case-studies/stream/design.typ"
#include  "case-studies/stream/implementation.typ"
#include  "case-studies/stream/state.typ"
#include  "case-studies/stream/pull.typ"
#include  "case-studies/stream/further.typ"
#include  "case-studies/stream/other.typ"
#include  "case-studies/stream/conclusions.typ"
// Case Study: Incremental Computing
#include  "case-studies/incremental/index.typ"
#include  "case-studies/incremental/design.typ"
#include  "case-studies/incremental/implementation.typ"
#include  "case-studies/incremental/dynamic.typ"
#include  "case-studies/incremental/effects.typ"
#include  "case-studies/incremental/direct.typ"
#include  "case-studies/incremental/conclusions.typ"

// Not included:
// - "case-studies/error-handling/index.typ" (DECISION: absorb into Monads or cut)
// - "case-studies/parser/*" (DECISION open; probably cut)

// Set styles apply only to the file in which they are defined,
// so we have to define it here rather than in backmatter.typ
#set heading(numbering: none)
#include  "parts/backmatter.typ"
#include  "parts/appendices.typ"
#include  "appendices/solutions.typ"
#include  "appendices/acknowledgements.typ"
#include  "bibliography.typ"
