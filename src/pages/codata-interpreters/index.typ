#import "../stdlib.typ": info, warning, solution, chapter, href
#chapter[Codata Interpreters]
<sec:codata-interpreters>

We've seen the duality between data and codata in many places, starting with @sec:codata.
In this chapter we apply that duality to interpreters,
building an interpreter using codata,
which contrasts with the data approach we saw in @sec:interpreters:reification.

Our example is a DSL for terminal interaction.
The terminal is familiar to most programmers, and terminal applications are common for developer focused tools. Most terminal features are controlled by writing so-called escape codes to the terminal. However, applications benefit from higher-level abstractions, motivating textual user interface (TUI) libraries that present a more ergonomic interface#footnote[
    If you're interested in TUI libraries you might like to look at the brilliantly named #href("https://github.com/ratatui/ratatui")[ratatui]  for Rust, Haskell's #href("https://github.com/jtdaugherty/brick")[brick], or #href("https://textual.textualize.io/")[Textual] for Python.
]. Our library will showcase codata interpreters, monads, and the central role of designing for composition and reasoning.
We'll finish by looking at the extensibility of codata interpreters,
which will show us their main limitation.
