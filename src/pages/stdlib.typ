// Colour palette, taken from the cat illustrations.
#let palette = (
    // Sage green, from the cats' eyes, darkened for contrast on white. Used
    // for links, callout bars, and lines in figures.
    accent: rgb("#4a6e42"),
    // The sage green of the cats' eyes. Used for large shapes in figures,
    // such as arrows, where the darker accent is too heavy.
    accent-light: rgb("#76956e"),
    // Mint, from the cats' eyes. Used for fills.
    mint: rgb("#cdffdd"),
    // Pink, from the cats' ears and tongues. Used for warnings, and as a
    // second colour in figures.
    pink: rgb("#dc6b6b"),
)

// A box with a coloured bar down the left. The background defaults to a pale
// tint of the bar colour.
#let callout(body, title: none, fill: blue, background: auto, title-color: white, body-color: black) = {
    block(
        stroke: (left: 8pt + fill),
        fill: if background == auto { color.mix((white, 88%), (fill, 12%)) } else { background },
        width: 100%,
        inset: 16pt
    )[
        #if title == none {
            text(body-color)[#body]
        } else {
            [
                #heading(depth: 4, numbering: none, outlined: false, title)
                #text(body-color)[#body]
            ]
        }
    ]
}

// Presets

#let info-color = palette.accent
#let warning-color = palette.pink

#let note = callout.with(
    fill: rgb(21, 30, 44),
    title-color: rgb(21, 122, 255),
    body-color: white)

#let info = callout.with(
    fill: info-color,
    background: color.mix((white, 55%), (palette.mint, 45%)),
    title-color: rgb(21, 122, 255),
    body-color: black)

#let warning = callout.with(
    fill: warning-color,
    background: color.mix((white, 90%), (palette.pink, 10%)),
    title-color: rgb(233, 151, 63),
    body-color: black)



// Exercises and solutions
    
#let exercise-counter = counter("exercise")
// Stores the title of the current exercise
#let exercise-title = state("exercise-title", "")
// Stores the label of the current exercise
#let exercise-label = state("exercise-label", none)
#let exercise(title) = context {
    exercise-counter.step()
    exercise-title.update(title)
    let exerciseLabel = label("exercise:" + exercise-counter.display())
    exercise-label.update(exerciseLabel)
    [
        #heading(depth: 4, numbering: none, outlined: false, "Exercise: " + title)
        #exerciseLabel
    ]
}

#let solution-counter = counter("solution")
#let solutions-state = state("solutions", ())
#let solution-heading(title, label) = {
    [
        #heading(depth: 4, numbering: none, outlined: false, "Solution " + solution-counter.display() + ": " + title)
        #label
    ]
}
#let solution(body) = block[
    #context {
        solution-counter.step()
        let solutionLabel = label("solution:" + solution-counter.display())
        let exerciseTitle = exercise-title.get()
        let exerciseLabel = exercise-label.get()
        let heading = solution-heading(exerciseTitle, solutionLabel)
        link(solutionLabel)[See the solution (Solution #solution-counter.display()).]
        solutions-state.update(s => {
            s.push(heading)
            s.push(body)
            s.push(par(link(exerciseLabel)[Return to the exercise.]))
            s
        })
    }
]
#let solutions = context {
    solutions-state.final().sum()
}


#let title = "Functional Programming Strategies"
#let subtitle = "In Scala with Cats"
#let authors = "Noel Welsh"

#let title-page(half: true) = {
  page(
    align(
      left + horizon,
      block(width: 90%)[
        #let v-space = v(2em, weak: true)
        #text(3em)[*#title*]

        #if not half [
            #v-space
            #text(1.6em, authors)

            #v-space
            #text([Draft built on #datetime.today().display()])
        ]
      ],
    ),
  )
}

// A link to an external site
#let href(destination, body) = {
    link(destination)[#body #footnote(destination)]
}

// A chapter heading
//
// Typical use is
// #chapter[Name] <sec:name>
#let chapter(name) = heading(depth: 1, supplement: "Chapter")[#name]

// A case study heading
//
// Typical use is
// #case-study[Name] <sec:case-study:name>
#let case-study(name) = heading(depth: 1, supplement: "Chapter")[Case Study: #name]

// A part heading
//
// Typical use is
// #part[Name] <label>
#let part = figure.with(
    // Matches the key of the counter above
    kind: "part",
    numbering: "I",
    supplement: "Part",
    // Empty caption so that parts can be included in the outline
    caption: []
)


#let narrative-cite(label) = {
    show cite.where(form: "prose"): it => {
        show "{": ""
        show "~": " ["
        show "}": "]"
        cite(it.key, style: it.style)
    }
    cite(label, form: "prose", style: "/fps-title.csl")
}


// A table that is styled with a line above and below the heading, and line
// below the final row in the table.
#let styled-table(columns: auto, alignment: auto, ..children) = {
    let content = children.pos()
    let num-rows = calc.ceil(content.len() / columns.len())
    let last-row = num-rows - 1

    show table.cell.where(y: 0): strong
    align(center,
        table(
            columns: columns,
            align: alignment,
            stroke: (x, y) => {
                if y == 0 {
                    // Header: line above and below
                    (top: 0.5pt + black, bottom: 0.5pt + black, left: none, right: none)
                } else if y == last-row {
                    // Last row: line below only
                    (bottom: 0.5pt + black, top: none, left: none, right: none)
                } else {
                    // Data rows: no lines
                    (top: none, bottom: none, left: none, right: none)
                }
            },
            ..content
        )
    )
}

// From https://forum.typst.app/t/how-can-i-disable-page-options-when-using-html-export/6589
//
// Allows us to use target function outside HTML export
#let target = dictionary(std).at("target", default: () => "paged")

// Fonts. These are bundled in the fonts directory at the root of the
// repository, and the build passes that directory to Typst with --font-path.
#let fonts = (
    body: "Source Serif 4",
    heading: "Lato",
    code: "Source Code Pro",
)

// The edition being built, set with `typst compile --input edition=...`.
//  - "pdf" (the default) is for reading on screen, and has equal left and
//    right margins.
//  - "print" is for a printed book, and has mirrored margins with a wider
//    inside margin for the binding.
#let edition = {
    let edition = sys.inputs.at("edition", default: "pdf")
    assert(
        edition in ("pdf", "print"),
        message: "Unknown edition " + repr(edition) + ". Expected \"pdf\" or \"print\"."
    )
    edition
}
