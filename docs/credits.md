# Credits

The package implements part of Handlebars' syntax from its documentation, and its
design follows gooseneck; this page names what it takes from each.

| Source | What the package takes |
|---|---|
| [gooseneck](https://github.com/paulosuzart/gooseneck), by Paulo Suzart, MIT license, read at `51534fb` | The idea and the shape: Handlebars templates in Goose, compiled once and kept, rendered from a program's typed struct, with errors that name where. Its typed contexts read a struct's fields through `const for`, as `template::render` does. The package takes no code from it: gooseneck turns the struct into a JSON document for each render, and the package walks the struct's fields directly ([architecture](architecture.md)). |
| [Handlebars](https://handlebarsjs.com) and handlebars.js 4.7.8, by Yehuda Katz and contributors, MIT license | The syntax the package supports, and its output: what is escaped and how, truthiness, `{{else}}`, the data variables, standalone lines, and `~`. `test/expected/cases.out` is what handlebars.js renders for `test/handlebars/cases.txt` ([development](development.md#check-against-handlebarsjs)). |
| [HttpArena](https://github.com/MDA2AV/HttpArena), by Diogo Martins, MIT license | The benchmark's page: its fortunes profile's rows (`data/pgdb-seed.sql`) and the template plod's entry renders them with. |
