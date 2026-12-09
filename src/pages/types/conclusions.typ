#import "../stdlib.typ": narrative-cite, href
== Conclusions <sec:types:conclusions>

In this chapter we've looked at using types to represent constraints,
which allows the compiler to help us ensure these constraints are met throughout our program.
We call this strategy "types as constraints".
We contrasted this strategy to the better known view of types that focuses on representation.
Finally, we saw opaque types as a lightweight tool that decouples types from their representation,
allowing us to define a type that is distinct but uses the same representation as some other type.

Type theory developed around the start of the twentieth century. It's part of a historical movement known as the foundational crisis of mathematics. This occurred when mathematicians attempted to formalize the core of mathematics in terms of sets and logic, and started to find paradoxes that suggested these foundations needed reworking. Type theory in particular was motivated by Russell's paradox, a problem found in naive set theory concerning the set of all sets that don't contain themselves. Right from the beginning the goal of type theory was to rule out certain problematic constructions, which is in the spirit of the types as constraints view presented here.

A major milestone in type theory was Bertrand Russell and Alfred North Whitehead's #narrative-cite(<russell10:principia>). This monumental three-volume work attempted to formalize the foundations of mathematics, and famously takes several hundred pages to reach a proof that 1 + 1 = 2, a result the authors remark is "occasionally useful". _Principia Mathematica_ took a decade to write; it would have been quicker but Russell and Whitehead had to first prove the existence of the table and chair before they could sit down to write#footnote[
    I joke, but Russell did open #narrative-cite(<russell01:problems>) by asking whether we can know that the table in front of him really exists.
].

About twenty years after the publication of _Principia Mathematica_, Alonzo Church developed the lambda calculus #cite(<church32:lambda>) as an alternative foundation for mathematics.
Church's original system, which combined the lambda calculus with logic, was shown to be
inconsistent. The pure lambda calculus survived as a model of computation, and adding types gave a consistent logic. The simply typed lambda calculus #cite(<church40:stlc>) has gone on to be the foundation of much type system research in programming languages.

#narrative-cite(<pierce02:tapl>) is the standard reference on modern type systems from a programming language perspective.
Pierce gives one definition of a type system as "a tractable syntactic method for proving the absence of certain program behaviors by classifying phrases according to the kinds of values they compute".
The introduction provides a very nice overview of the role of type systems in programming languages, as well as pointers to the broader study of type systems in mathematics and philosophy. 

Most of programming language theory has focused on the intensional view, where a type is defined by its constraints. Practice has focused on the extensional view, where a type is defined by its representation. This was a natural starting point when developing a compiler that needs to know how data is laid out in memory.
However, there have consistently been dissenting voices.
For example, #narrative-cite(<morris73:types>) is a very early paper (typewritten in two-column justified text, a truly virtuoso performance on the typewriter!) that also presents the intensional view of types. I feel it ends a bit abruptly, but has the seed of many ideas that would only be fully developed much later. You can see the suggestion of opaque types as discussed in this chapter, and also module systems and existential types.
The best recent presentation for practitioners is perhaps Alexis King's blog post #href("https://lexi-lambda.github.io/blog/2019/11/05/parse-don-t-validate/")[Parse, don't validate].
In modern practice, with languages like Scala, Rust, and TypeScript, the practitioner's view is increasingly aligning with the theoretician's.

Having said that types are not sets, it feels only fair to mention there are type systems that do treat types as sets. #narrative-cite(<castagna23:elixir>) describes one such system. 
These type systems have a very different feel to conventional type systems.

I'm very far from an expert in mathematical type theory. As such, I found #narrative-cite(<klev19:comparison>) useful to relate type theory to something I better understand, set theory.
