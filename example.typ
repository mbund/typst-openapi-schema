#import "./lib.typ": spec

#show link: set text(fill: blue)
#show link: underline
#set heading(numbering: "1.")

#outline()

#let api = spec(json("petstore.json"))

#api.render
