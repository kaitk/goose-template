# Architecture

How the package works, for its users. The decisions behind it, each dated, are in
[decisions](decisions.md).

## Parse once

`template::parse(text)` reads the template once, usually as the program starts, into
a `Template`: a copy of the text, and a list of ops. An op is one of:

- text, a span of the copy, written as it is;
- a slot, `{{path}}` escaped or `{{{path}}}` and `{{&path}}` raw, whose path is a span
  of the copy too, `this` and `./` removed, its segments split by `.`;
- a block, `{{#if}}`, `{{#unless}}`, or `{{#each}}`, which knows where its body ends,
  at its `{{else}}` or its close, and where the block ends;
- an `{{else}}`, which skips to the end of its block, and the block's close.

Comments, standalone lines, and the whitespace `~` trims are dropped while parsing,
so a render never sees them. A template that can't be parsed has no ops and an
`error` that names the line: `line 3: {{/each}} closes {{#if}} from line 2`.

A `Template` is flat data that holds no reference, so a global one is copied into
each thread that uses it, as goose-http's workers have their globals.

## Render from typed values

`template::render(t, value, out)` walks the ops once and appends to `out`. Nothing is
converted first: a slot finds its value by walking the path through the struct's
fields, with a `const for` over the fields of each struct type it meets, which Goose
specializes for that type at compile time. The cost of a slot is a compare of each
segment with the names of the fields before the one it names; the field's value is
then read in place.

The value's type picks what a slot does with it, through overloads:

| Value | `{{path}}` writes | Truthy when | `{{#each}}` |
|---|---|---|---|
| any integer type | its digits | not 0 | is falsy |
| `f32`, `f64` | its digits, a whole number below 2^53 without `.0`, as JavaScript writes it | not 0 | is falsy |
| `bool` | `true` or `false` | true | is falsy |
| a `u8` array of any kind | its bytes, escaped | not empty | is falsy |
| a slice or array of anything else | nothing | not empty | runs its body for each element, with `@index`, `@first`, and `@last` |
| a struct | nothing | always | is falsy |
| a missing field | nothing | never | is falsy |

A falsy block runs its `{{else}}` part. A field of any other type, such as an enum or
an optional, doesn't compile, even when no slot names it: the `const for` reaches
every field.

Escaping copies each stretch with nothing to escape in one append, and finds the next
byte to escape with std's `find_any`, 16 bytes a step. It escapes what handlebars.js does: `&`, `<`, `>`, `"`,
`'`, `` ` ``, and `=`, as `&amp;`, `&lt;`, `&gt;`, `&quot;`, `&#x27;`, `&#x60;`, and
`&#x3D;`.

## What isn't Handlebars here

The syntax that would need the context's parent, a value Goose can't store, or a
render that calls back into itself isn't supported, and is a parse error that says so:

- `{{#with}}`, `../` paths, and `@root`: each would make the walk recurse through one
  type, which Goose allows only in a `recursive fn` that can't inline. Dotted paths
  reach the same fields.
- Helpers, `{{else if}}` chains, block parameters (`as |x|`), and partials. A helper
  would be a block given to `render`; none is needed yet.
- `@key`, and `{{#each}}` over a struct's fields.
- Optionals and enums as fields.
