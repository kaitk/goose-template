# Decisions

Each decision is dated, with its reason and the trade-off that matters. How the
package works now is in [architecture](architecture.md).

## A package of its own, with no dependency (2026-12-11)

The engine began as plod's answer to HttpArena's fortunes profile, whose standard mode
asks for a real template engine: a documented syntax, interpolation, loops and
conditions, and HTML escaping by default, with the template in a file of its own.
gooseneck, which plod's entry used, spent about 30% of the profile's cycles
converting each page's context to JSON and escaping byte by byte. The engine is a
package of its own rather than a module of plod's, so that any Goose program can use
it: its input is a template's text and the program's values, its output is appended
to the caller's buffer, and it imports nothing but Goose's `std`.

Rejected: a module in plod, which would tie a general tool to one framework; and a
faster path in gooseneck, whose design converts the context on purpose, to serve its
JSON contexts and helpers through one evaluator.

## Typed contexts, walked in place (2026-12-11)

`render` reads the program's struct through `const for` over its fields, specialized
for each struct type. Nothing is converted, copied, or allocated per render. The cost:
a context's fields must be integers, floats, `bool`, strings, slices, or structs of
these, and a field of another type stops the program compiling, even when no template
names it. JSON contexts aren't supported; a program with JSON parses it into a struct
first.

Rejected: resolving each slot's path to a field index when the template is parsed,
which needs the context's type at parse time and a typed check pass beside the
render. A slot's name compare costs a few cycles a field; escaping costs far more.

## Handlebars' core, and errors for the rest (2026-12-11)

The package supports what a page needs without helpers: slots escaped and raw,
`#if`, `#unless`, `#each` with `{{else}}`, the loop's data variables, dotted paths,
comments, `\{{`, `~`, and standalone lines, and renders them as handlebars.js 4.7.8
does, which a test checks case by case. Syntax it doesn't support is a parse error
that names it, never text passed through.

`{{#with}}`, `../`, and `@root` are left out: each makes the walk recurse within one
type, which Goose allows only in a `recursive fn`, so the render's hot loop would lose
its inlining for a feature dotted paths replace.

## Escaping by runs (2026-12-11)

Escaping appends each stretch with nothing to escape whole, instead of a byte at a
time. It escapes the seven bytes handlebars.js does, `=` and `` ` `` beside HTML's
five, so that output matches handlebars.js byte for byte.

Since 2026-12-12 std's `find_any` finds the next byte to escape, 16 bytes a step on
x86-64 and AArch64, where a 256-entry table looked at each byte: on the fortunes page
the table took about 10 instructions a byte, most of the render. Rejected: testing 8
bytes at a time in Goose (SWAR), with four word tests for the seven bytes. It
rendered the fortunes page in 245 K instructions where `find_any` takes 142 K
([results](results.md)).
