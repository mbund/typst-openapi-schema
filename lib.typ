#import "@preview/cmarker:0.1.6": render

#let resolve-ref(data, ref-string) = {
  let path = ref-string.trim("#/", at: start)
  let parts = path.split("/")

  let result = data
  for part in parts {
    result = result.at(part)
  }

  result
}

#let jsonify(j, i: 0) = {
  if type(j) == dictionary {
    [`{` \ ]
    for (ii, (k, v)) in j.pairs().enumerate() {
      h((i+1) * 1em)
      jsonify(k, i: i+1)
      [`: `]
      jsonify(v, i: i+1)
      if ii < j.len() - 1 {
        [`,`]
      }
      linebreak()
    }
    h(i * 1em)
    [`}`]
  } else if type(j) == array {
    [`[` \ ]
    for (ii, v) in j.enumerate() {
      h((i+1) * 1em)
      jsonify(v, i: i+1)
      if ii < j.len() - 1 {
        [`,`]
      }
      linebreak()
    }
    h(i * 1em)
    [`]`]
  } else if type(j) == str {
    if j.starts-with("#/definitions/") {
      link(label(j.slice(14)), underline(text(blue, raw(json.encode(j)))))
    } else {
      text(green, raw(json.encode(j)))
    }
  } else if type(j) == int {
    text(blue, raw(json.encode(j)))
  } else if type(j) == bool {
    text(red, raw(json.encode(j)))
  }
}

#let pretty-schema(t) = {
  if "schema" in t {
    jsonify(t.schema)
  } else if "type" in t {
    if t.type == "array" {
      jsonify((
        type: "array",
        items: t.items,
      ))
    } else {
      raw(t.type)
      if "format" in t { raw(" (" + t.format + ")") }
    }
  } else [_none_]
}

#let spec(data) = {
  (
    data: data,
    render: {
      {
        show heading: none
        heading(level: 1)[#data.info.title #if "version" in data.info [ v#data.info.version]]
      }
      heading(level: 1, outlined: false)[
        #data.info.title
        #if "version" in data.info [
          #text(size: 0.8em, weight: "regular")[ v#data.info.version]
        ]
        #h(1fr)
        #text(size: 0.8em, weight: "regular")[ OAS #data.swagger]
      ]

      if "description" in data.info [
        #render(data.info.description)
      ]

      if "termsOfService" in data.info [
        #par[#link(data.info.termsOfService, [Terms of Service])]
      ]

      if "contact" in data.info [
        #let name = if "name" in data.info.contact { data.info.contact.name } else { "the developer" }

        #if "url" in data.info.contact [
          #par[#link(data.info.contact.url, [Contact #name])]
        ] else if "email" in data.info.contact [
          #par[#link("mailto:" + data.info.contact.email, [Contact #name])]
        ]
      ]

      if "license" in data.info [
        #if "url" in data.info.license [
          #par[#link(data.info.license.url, data.info.license.name)]
        ] else if "identifier" in data.info.license [
          #par[#link("https://spdx.org/licenses/" + data.info.license.identifier + ".html", data.info.license.name)]
        ]
      ]

      for tag in data.tags {
        {
          show heading: none
          heading(level: 2)[#strong([#raw(tag.name):]) #if "description" in tag { tag.description }]
        }
        heading(level: 2, outlined: false)[
          #raw(tag.name)
          #if "description" in tag [
            #text(size: 0.75em, weight: "regular")[ #tag.description]
          ]
          #if "externalDocs" in tag [
            #let description = if "description" in tag.externalDocs { tag.externalDocs.description } else { "Find out more" }
            #h(1fr)
            #text(size: 0.8em, weight: "regular")[#link(tag.externalDocs.url, description)]
          ]
        ]

        for (path, details) in data.paths {
          for (method, details) in details {
            if "tags" in details and not details.tags.contains(tag.name) { continue }
            box({
              let color = if method == "get" { rgb("#61affe") }
                          else if method == "post" { rgb("#49cc90") }
                          else if method == "put" { rgb("#fca130") }
                          else if method == "delete" { rgb("#f93e3e") }
                          else { rgb("ebebeb") }

              {
                show heading: none
                heading(level: 3)[#raw(upper(method)) #raw(path)]
              }
              block(fill: color.lighten(80%), inset: 4pt, radius: 2pt, stroke: 0.75pt + color.lighten(10%),
                grid(columns: (auto, auto, 1fr), column-gutter: 5pt, align: horizon,
                  box(fill: color.lighten(10%), inset: 4pt, width: 4em, align(center, text(white, strong(raw(upper(method)))))),
                  raw(path),
                  if "summary" in details { text(size: 0.8em, details.summary) }
                )
              )
              if "description" in details { render(details.description) } else {}
              if "parameters" in details and details.parameters.len() > 0 {
                par()[*Parameters*]
                table(columns: 4, stroke: none,
                  [*Name*], [*Kind*], [*Description*], [*Type*],
                  ..details.parameters.map((param) => (
                    raw(param.name) + if "required" in param and param.required { strong(text(red, " *" + super("required"))) },
                    raw(param.in),
                    if "description" in param { render(param.description) } else [_none_],
                    pretty-schema(param),
                  )).flatten(),
                )
              }
              if "responses" in details and details.responses.len() > 0 {
                par()[*Responses*]
                table(columns: 3, stroke: none,
                  [*Code*], [*Description*], [*Type*],
                  ..details.responses.pairs().map(((code, response)) => (
                    raw(code),
                    if "description" in response { render(response.description) } else [_none_],
                    pretty-schema(response),
                  )).flatten(),
                )
              }
            })
          }
        }
      }

      heading(level: 2)[Definitions]
      for (name, definition) in data.definitions {
        [
          #heading(level: 3)[#raw(name)]
          #label(name)
        ]
        [#jsonify(definition)]
      }
    }
  )
}
