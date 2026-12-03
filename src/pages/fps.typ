#import "stdlib.typ": title, authors, target, fonts, edition, palette

#set document(
    title: title,
    author: authors
)


// Default styling
//
// The page is 7.5in x 9.25in. Both editions have a 5.75in text width, which
// gives about 75 characters per line of body text and 80 of code.
#show: it => context {
  if target() == "html" { it }
  else {
      set page(
          width: 7.5in,
          height: 9.25in,
          margin: if edition == "print" {
              (inside: 1in, outside: 0.75in, y: 0.875in)
          } else {
              (x: 0.875in, y: 0.875in)
          }
      )
      it
  }
}

#set text(font: fonts.body, size: 11pt)
// Typst's default second level marker (‣) isn't in the body font
#set list(marker: ([•], [–]))

#show raw: set text(font: fonts.code)
// Typst sets raw text at 0.8em, and a relative size here is multiplied by
// that. This makes inline code 0.95em of the surrounding text, which matches
// the x-heights of the body and code fonts.
#show raw.where(block: false): set text(size: 0.95em / 0.8)
#show raw.where(block: true): set block(fill: rgb("F7F7F7"), inset: 8pt, width: 100%)
#show raw.where(block: true): set text(size: 9pt)

// Table styling
#set table(
    inset: 8pt,
    stroke: (_, y) => if y >= 0 { (top: 0.8pt) }
)
#show table.cell: set align(start)
#show table.cell.where(y: 0): set text(weight: "bold")

// Figure styling. Restricted to image and table figures so the "part"
// figures, used for part titles, are unaffected.
#let content-figure = figure.where(kind: image).or(figure.where(kind: table))
// More whitespace around figures, and between the figure and its caption
#show content-figure: set block(above: 2em, below: 2em)
#set figure(gap: 1em)
// Captions use the same size as footnotes (Typst's default footnote size)
#show figure.caption: set text(size: 0.85em)


// Front matter
#include "parts/frontmatter.typ"

// Main matter
#show link: set text(palette.accent)

#pagebreak(to: "odd")
#show: it => context {
    if target() == "html" { it }
    else {
        set page(numbering: "1")
        it
    }
}
#set heading(numbering: "1.")
#counter(page).update(1)
#counter(heading).update(0)

// The main matter is organized into parts
// Start parts on an odd page
#show figure.where(kind: "part"): it => {
    pagebreak(weak: true, to: "odd")
    set text(
        font: fonts.heading,
        size: 12pt * 1.333 * 1.333 * 1.333
    )
    let title = [#it.supplement #it.counter.display(it.numbering): #it.body]
    // PDF bookmarks are only created for headings, so emit an invisible
    // heading for the part. It is hidden by the level 1 heading rule below.
    heading(
        level: 1,
        numbering: none,
        outlined: false,
        bookmarked: true,
        supplement: [Part],
        title
    )
    align(left)[
        #strong[#title]
    ]
}
#show heading.where(level: 1): it => {
    // Invisible heading created by a part. See the part rule above.
    if it.supplement == [Part] { return none }
    // Chapter heading starts on an odd page. Don't create a page break if the
    // page is already empty.
    pagebreak(weak: true, to: "odd")
    set text(
        font: fonts.heading,
        size: 12pt * 1.333 * 1.333 * 1.333)
    it
    v(12pt * 1.333)
}
#show heading.where(level: 2): it => {
    v(12pt)
    set text(
        font: fonts.heading,
        size: 12pt * 1.333 * 1.333)
    it
    v(12pt * 1.333)
}
#show heading.where(level: 3): it => {
    v(12pt / 1.2)
    set text(
        font: fonts.heading,
        size: 12pt * 1.333)
    it
    v(12pt)
}
#show heading.where(level: 4): it => {
    v(12pt / 1.2 / 1.2)
    set text(
        font: fonts.heading,
        size: 12pt)
    it
    v(12pt)
}

#include "toc.typ"
