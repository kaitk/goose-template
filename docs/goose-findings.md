# Goose findings

Compiler and stdlib gaps found while writing the package, each with the Goose commit
it was found on and how the package works around it. Bugs come first and feature
requests after, each part from the least work a fix is expected to take to the most.
An entry goes once the pin has its fix.

## Bugs

None yet.

## Feature requests

### A literal argument makes integer overloads tie

Found on `v2026.6` (`052dc6f`), 2026-12-11. An `i32` argument picks the `i32`
overload over the `i64` one, until another argument is a literal: then the call is
ambiguous, though that argument's parameter has the same type in both overloads.

```goose
import std;
fn h(v: i32, r: i32) -> i64 { 32 }
fn h(v: i64, r: i32) -> i64 { 64 }
fn main() {
    let n: i32 = 1;
    let r: i32 = 0;
    print(h(n, r));   // 32
    print(h(n, 0));   // error: ambiguous call to h
}
```

This is what the spec specifies (§7.1): a candidate ranks by its worst argument, and
literal fit and widening share one rank, so both candidates rank as coercion. Changing
it is a spec proposal, not a bug fix. It isn't reported to the maintainer
(2026-12-11).

Workaround: `template.goose` passes `RANK`, a typed `let` global, where a literal
would do.
