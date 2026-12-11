# Benchmarks

- Every number comes with how it was measured: machine, OS, Goose release, C compiler
  and flags, command, and run count. A result without them doesn't go in a doc.
- `bench/fortunes.goose` checks that both engines give the same page before it times
  them; a change that makes them differ is fixed before anything is measured.
- Losses are recorded as plainly as wins.
