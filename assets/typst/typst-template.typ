// ---------------------------------------------------------------------------
// Drift & Diffusion — separata en PDF (Typst).
// Una página de revista sobria: cabecera con volumen y número entre filetes,
// título, autor y afiliación, resumen, cuerpo a una columna en New Computer
// Modern (el mismo diseño que Latin Modern del sitio), secciones «§ 1.»,
// cabeceras corridas y pie con la dirección web. Colores con significado:
// carmín (deriva) y azul de Prusia (difusión).
// ---------------------------------------------------------------------------

#let dd-ink = rgb("#17150f")
#let dd-muted = rgb("#57534b")
#let dd-rule = rgb("#cfcac0")
#let dd-carmine = rgb("#a3161d")
#let dd-prussian = rgb("#1d3d70")
#let dd-wash = rgb("#f3f1ec")

#let dd-caps(body) = text(font: "New Computer Modern", features: ("smcp",), tracking: 0.06em, body)

// Epígrafe: cita centrada y fuente en versalitas
#let dd-epigraph(quote, source) = block(width: 100%, above: 1.4em, below: 1.8em)[
  #align(center)[
    #block(width: 78%)[
      #set par(justify: false, leading: 0.6em)
      #set align(center)
      #text(style: "italic", size: 1.05em)[#quote]
      #v(0.35em)
      #text(size: 0.82em, fill: dd-muted)[#text(fill: dd-carmine)[—] #dd-caps(lower(source))]
    ]
  ]
]

// «A little history»: recuadro con filete doble arriba
#let dd-history(body) = block(width: 100%, above: 1.8em, below: 1.2em, breakable: false, inset: (top: 0.7em), stroke: (top: 1.6pt + dd-ink))[
  #block(above: 0pt, below: 0.6em)[#text(fill: dd-carmine, size: 0.9em)[#dd-caps("a little history")]]
  #set text(size: 0.94em)
  #body
]

// Notas al margen: en la separata, un aparte breve con filete carmín
#let dd-note(body) = block(width: 100%, above: 0.9em, below: 0.9em, breakable: false, inset: (left: 0.8em, y: 0.15em),
  stroke: (left: 1.2pt + dd-carmine))[
  #set text(size: 0.86em, fill: dd-muted)
  #set par(justify: false)
  #body
]

// Recuadros (callouts de Quarto) con la paleta del sitio: fondo de papel lavado y
// filete azul de Prusia. Redefine la función que Quarto usa para dibujarlos.
#let callout(body: [], title: [], ..rest) = block(width: 100%, above: 1.3em, below: 1.3em, breakable: false,
  inset: (x: 1em, y: 0.85em), fill: dd-wash, stroke: (left: 2pt + dd-prussian))[
  #text(fill: dd-prussian, size: 0.95em)[#dd-caps(title)]
  #v(0.25em)
  #set text(size: 0.95em)
  #body
]

#let offprint(
  title: none,
  description: none,
  author: none,
  affiliation: none,
  date: none,
  jline: none,
  keywords: (),
  slug: none,
  cite: none,
  lang: "en",
  doc,
) = {
  let url = if slug != none { "https://driftdiffusion.com/posts/" + slug + "/" } else { "https://driftdiffusion.com/" }
  set document(title: title, author: if author != none { author } else { () })
  set page(
    paper: "a4",
    margin: (x: 2.7cm, top: 2.6cm, bottom: 2.6cm),
    header: context {
      if counter(page).get().first() > 1 [
        #set text(size: 8.5pt, fill: dd-muted)
        #dd-caps("drift & diffusion") #h(1fr) #emph(title)
        #v(-0.55em)
        #line(length: 100%, stroke: 0.4pt + dd-rule)
      ]
    },
    footer: context [
      #set text(size: 8.5pt, fill: dd-muted)
      #if url != none [#link(url)[#url.replace("https://", "")]]
      #h(1fr)
      #counter(page).display("1") / #counter(page).final().first()
    ],
  )
  set text(lang: lang, font: "New Computer Modern", size: 10.5pt, fill: dd-ink, hyphenate: true)
  show math.equation: set text(font: "New Computer Modern Math")
  set par(justify: true, leading: 0.62em, spacing: 0.95em, first-line-indent: 0pt)
  show link: it => text(fill: dd-prussian, it)
  show ref: it => text(fill: dd-prussian, it)

  // Secciones «§ 1.» y subsecciones «1.1»
  set heading(numbering: (..n) => {
    let n = n.pos()
    if n.len() == 1 { "§ " + str(n.first()) + "." } else { n.map(str).join(".") }
  })
  show heading: set text(weight: "regular")
  show heading.where(level: 1): it => block(above: 1.7em, below: 0.8em, sticky: true)[
    #set text(size: 13pt)
    #if it.numbering != none [#text(fill: dd-carmine)[#counter(heading).display(it.numbering)] #h(0.4em)]
    #it.body
  ]
  show heading.where(level: 2): it => block(above: 1.3em, below: 0.6em, sticky: true)[
    #set text(size: 11pt, style: "italic")
    #if it.numbering != none [#counter(heading).display(it.numbering) #h(0.3em)]
    #it.body
  ]

  // Figuras y tablas: pie pequeño con «Fig. 1.» en versalitas carmín
  show figure.caption: it => {
    set text(size: 8.8pt)
    set par(justify: false, leading: 0.55em)
    block(width: 100%, above: 0.7em)[
      #text(fill: dd-carmine)[#dd-caps(lower(it.supplement)) #context it.counter.display(it.numbering).]
      #h(0.3em) #it.body
    ]
  }
  show figure: set block(above: 1.4em, below: 1.4em)
  // figuras flotantes, como en una revista: arriba o abajo de la página, sin huecos
  set figure(placement: auto)
  set place(clearance: 1.6em)
  set table(stroke: none, inset: (x: 6pt, y: 4.5pt))
  show table: it => block(stroke: (top: 1pt + dd-ink, bottom: 1pt + dd-ink), inset: (y: 2pt), it)
  show table.cell.where(y: 0): set text(weight: "bold")
  show table: set text(size: 9.2pt)
  // Bibliografía (bloque <refs> de citeproc): con título y en cuerpo menor
  show <refs>: it => {
    heading(level: 1, numbering: none)[References]
    set text(size: 9pt)
    set par(justify: false)
    it
  }

  // ---- Cabecera de la primera página ---------------------------------------
  block(width: 100%, below: 1.6em)[
    #line(length: 100%, stroke: 1.6pt + dd-ink)
    #v(-0.62em)
    #line(length: 100%, stroke: 0.5pt + dd-ink)
    #v(-0.15em)
    #set text(size: 8.8pt)
    #grid(columns: (1fr, auto), align: (left, right),
      [#text(fill: dd-carmine)[#dd-caps("drift & diffusion")]],
      [#text(fill: dd-muted)[#if jline != none { dd-caps(lower(jline)) }]])
  ]
  block(width: 100%, below: 0.9em)[
    #set par(justify: false, leading: 0.5em)
    #text(size: 22pt)[#title]
  ]
  if author != none {
    block(below: 1.2em)[
      #text(size: 11pt)[#dd-caps(author)]
      #if affiliation != none [ \ #text(size: 9pt, style: "italic", fill: dd-muted)[#affiliation]]
      #if date != none [ \ #text(size: 9pt, fill: dd-muted)[#date]]
    ]
  }
  if description != none {
    block(width: 100%, inset: (x: 1.1em, y: 0.9em), fill: dd-wash, below: 0.6em)[
      #set text(size: 9.6pt)
      #text(fill: dd-carmine, weight: "bold")[Abstract.] #description
      #if keywords.len() > 0 [
        #v(0.3em)
        #text(fill: dd-carmine, weight: "bold")[Keywords.] #keywords.join(", ")
      ]
    ]
  }
  v(0.6em)

  doc

  if cite != none {
    block(width: 100%, above: 2em, inset: (top: 0.7em), stroke: (top: 0.5pt + dd-rule))[
      #set text(size: 8.8pt, fill: dd-muted)
      #set par(justify: false)
      #text(fill: dd-carmine)[#dd-caps("cite as")] #h(0.4em) #cite
    ]
  }
}
