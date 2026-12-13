#show: doc => offprint(
$if(title)$
  title: [$title$],
$endif$
$if(description)$
  description: [$description$],
$endif$
$if(dd-author)$
  author: "$dd-author$",
$endif$
$if(dd-affiliation)$
  affiliation: [$dd-affiliation$],
$endif$
$if(date)$
  date: [$date$],
$endif$
$if(dd-jline)$
  jline: "$dd-jline$",
$endif$
$if(keywords)$
  keywords: ($for(keywords)$[$keywords$],$endfor$),
$endif$
$if(dd-slug)$
  slug: "$dd-slug$",
$endif$
$if(dd-cite)$
  cite: [$dd-cite$],
$endif$
  doc,
)
