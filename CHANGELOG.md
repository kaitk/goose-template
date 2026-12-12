# Changelog

What each tag adds. Each release names the Goose compiler it was built and tested with.

## v0.0.2 (2026-12-12)

Built and tested with Goose `v2026.6`.

Changed:

- `template::render` takes about half the instructions: escaping finds the next byte
  to escape with std's `find_any`, 16 bytes a step, and the walk reads the template's
  ops once per render and matches field names in place. The fortunes page renders in
  142 K instructions where it took 266 K; output is unchanged.

## v0.0.1 (2026-12-11)

The package's first version, built and tested with Goose `v2026.6`.

Added:

- `template::parse(text)`, and `template::render(t, value, out)`, which appends the
  page to `out` from a struct of the program's own types: Handlebars' `{{path}}`,
  escaped as handlebars.js escapes, `{{{path}}}` and `{{&path}}`, `{{#if}}`,
  `{{#unless}}`, `{{#each}}`, `{{else}}`, `@index`, `@first`, `@last`, dotted paths,
  comments, `\{{`, `~`, and standalone lines. A template that can't be parsed gives an
  error with its line.
