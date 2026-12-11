# goose-template

Handlebars templates for [Goose](https://github.com/aardappel/goose): parsed once, and
rendered straight into your buffer from your program's own structs. Nothing is
converted to JSON or another document first, nothing is allocated per render, and HTML
escaping is on by default, as handlebars.js does it. Goose alone, with no other package
and no C. Its first user is the fortunes route of plod's
[HttpArena](https://github.com/MDA2AV/HttpArena) entry.

The design follows [gooseneck](https://github.com/paulosuzart/gooseneck), a fuller
Handlebars engine in Goose with helpers, partials, and JSON contexts
([credits](docs/credits.md)). goose-template does less, and does it in place: see
[Benchmarks](#benchmarks).

## Status

🟢 works · 🟡 partial or next · 🔴 not yet

| | Feature | Notes |
|---|---|---|
| 🟢 | `{{path}}`, escaped | `&`, `<`, `>`, `"`, `'`, `` ` ``, and `=`, as handlebars.js escapes them. |
| 🟢 | `{{{path}}}` and `{{&path}}`, raw | |
| 🟢 | `{{#if}}`, `{{#unless}}`, `{{#each}}`, `{{else}}` | Handlebars' truthiness: false, 0, "", an empty list, and a missing field are falsy. `{{^}}` is `{{else}}`. |
| 🟢 | `@index`, `@first`, `@last` | Inside `{{#each}}`. |
| 🟢 | Paths | `name`, `a.b.c`, `this`, `.`, `this.name`, `./name`. |
| 🟢 | Comments, `\{{`, `~`, standalone lines | As handlebars.js renders them. |
| 🟢 | Parse errors with the line | `line 3: {{/each}} closes {{#if}} from line 2`. |
| 🔴 | Helpers, partials, `{{#with}}`, `{{else if}}`, `../`, `@root`, `@key`, block parameters | A parse error that names what isn't supported ([architecture](docs/architecture.md#what-isnt-handlebars-here)). |
| 🔴 | Optionals and enums in a context | Don't compile. |

Every case in `test/handlebars/cases.txt` renders byte for byte as handlebars.js 4.7.8
renders it ([development](docs/development.md#check-against-handlebarsjs)).

## Quick start

```goose
import std;
import template from "github.com/kaitk/goose-template@<commit>";

struct Fortune { id: i64, message: const u8[:] }
struct Page { title: const u8[:], fortunes: const Fortune[:] }

// Parsed once, as the program starts; a global is copied into each thread.
var page = template::parse("""
    <h1>{{title}}</h1>
    <table>
    {{#each fortunes}}
    <tr><td>{{id}}</td><td>{{message}}</td></tr>
    {{else}}
    <tr><td>No fortunes.</td></tr>
    {{/each}}
    </table>
    """);

fn main() {
    if page.error.len > 0 { abort(page.error); }   // such as "line 4: {{#each}} never closed"
    var list: Fortune[>..] = [];
    list.push(Fortune { id: 11, message: "<script>alert(\"hi\")</script>" });
    var out: u8[>..] = [];
    template::render(page, Page { title: "Fortunes", fortunes: list }, out);
    print(out);
}
```

The package has no tag yet: import it at a commit of `main`.

## API

All in namespace `template`.

- `template::parse(text) -> Template`: parses `text`, which the template copies. A
  template that can't be parsed has an `error`, `line <n>: <what>`, and renders
  nothing; check it once, where the program starts.
- `template::render(t, value, out)`: appends `t` rendered with `value`, a struct, as
  its context, to `out`, a `u8[>..]`. A field may be any integer type, `f32` or `f64`,
  `bool`, a `u8` array of any kind (a string), a slice or array of these or of structs,
  or a struct of these. [Architecture](docs/architecture.md#render-from-typed-values)
  says what each writes and when it is truthy.

## Benchmarks

HttpArena's fortunes page, 201 rows, each with `&`, `'`, `"`, or an em dash, rendered by
`bench/fortunes.goose` ([results](docs/results.md)):

| Engine | Per page, median | Pages a second, one core |
|---|---:|---:|
| goose-template | 13.9 µs | about 72,000 |
| gooseneck | 70-74 µs | about 14,000 |

On an AMD Ryzen 7 PRO 6850U under Linux in WSL2, with Goose `v2026.6` and gcc 15 at
`-O2`, both giving the same 24,949 bytes.

## License

Licensed under either of the [Apache License, Version 2.0](LICENSE-APACHE) or the
[MIT license](LICENSE-MIT), at your option. Unless you state otherwise, any
contribution you submit for inclusion, as defined in the Apache-2.0 license, is
licensed the same way, without any additional terms or conditions.
