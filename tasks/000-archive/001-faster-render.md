# 001: A cheaper render

Status: done

In HttpArena's fortunes, Plod's `/fortunes` spent about 290 K of its ~468 K user
instructions per request in `template::render` (2026-12-12): escaping a byte at a
time through a table took most of it, and the per-row walk re-read each op through
the `Template`'s variable-length members, copied it, and scanned each slot's path for
its `.` before comparing names.

## Acceptance criteria

- [x] Escaping finds the next byte to escape many bytes a step, and appends clean
  stretches whole; output stays byte-identical to handlebars.js's
- [x] Tests for an escaped byte at every position of strings up to 40 bytes, beside a
  second one, and for those bytes with their top bit set
- [x] The render reads the template's ops and source as slices once, takes each op by
  reference, and matches a field name without scanning the path first
- [x] `template::parse` and `template::render` unchanged
- [x] Instructions per render of the fortunes page, before and after ([results](../../docs/results.md))
- [x] HttpArena fortunes A/B with Plod's entry, user instructions per request

## Outcome (2026-12-12)

The fortunes page renders in 142 K user instructions where it took 266 K, and in
7.3 µs where it took 13.9 µs. Through Plod's entry, fortunes takes 313.6 K user
instructions per request where it took 468.1 K, and serves 55.2-55.7 K requests per
second where it served 43.0-43.8 K ([results](../../docs/results.md)).

Each field name is still compared per row: matched in place, it costs a few
instructions, so resolving names once per section wouldn't pay for its machinery
([decision](../../docs/decisions.md#typed-contexts-walked-in-place-2026-12-11)). An
8-byte SWAR test in Goose was slower than `find_any`
([decision](../../docs/decisions.md#escaping-by-runs-2026-12-11)).
