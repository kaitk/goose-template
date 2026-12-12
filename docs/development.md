# Development

The package is Goose alone, one file, `template.goose`, with no C and no other
package, so it builds wherever the Goose compiler does.

## Layout

```text
template.goose      the package: parse, render, and escaping
test/<area>/        tests, one program each; test/expected/ their golden files
test/run_tests.py   the test runner
test/handlebars/    the cases checked against handlebars.js, and their context
bench/fortunes.goose  HttpArena's fortunes page, timed against gooseneck
scripts/goose.sh    the Goose pin, fetched on first use
scripts/test.sh     every check the repository has
scripts/handlebars.mjs  test/handlebars/cases.txt rendered by handlebars.js
```

## Toolchain

| Tool | Requirement | Purpose |
|---|---|---|
| Goose | the release `scripts/goose.sh` pins | everything |
| C compiler | what `goose build` finds: clang or gcc; on Windows, clang-cl, MSVC, or clang | `goose build`, for the tests at -O0 and -O2 and the benchmark |
| Python | 3, standard library alone | `test/run_tests.py` |
| POSIX shell, curl, shasum or sha256sum | on `PATH` | `scripts/goose.sh` and `scripts/test.sh` |
| Node.js | 18 or later, with `handlebars` 4.7.8 from npm | only to check `test/expected/cases.out` against handlebars.js |

## Set up the Goose compiler

The scripts use the Goose release pinned in `scripts/goose.sh` (`v2026.6`) unless told
otherwise. The first script that needs the compiler downloads the release's archive
for the platform from [the releases page](https://github.com/aardappel/goose/releases),
checks its SHA-256, and unpacks it into `build/goose-v2026.6-<platform>/`; later runs
reuse it. Run `scripts/goose.sh` to fetch it and print the compiler's path. `GOOSE`
names another compiler, and `GOOSE_COMMIT` builds that commit of Goose from source.
`scripts/goose.sh` is the same script as goose-hash's and goose-http's: keep them the
same.

## Test

```sh
scripts/test.sh                       # every check
python3 test/run_tests.py             # the tests alone
python3 test/run_tests.py render -v   # one area, passes printed too
python3 test/run_tests.py --bless     # write each test's output as its golden file
```

`test/run_tests.py` checks each `// error:` fixture with `goose --multi-test --check`,
then builds each test with `goose build` at -O0 and at -O2 and runs it, the tests in
parallel. A test passes when its stdout is `test/expected/<name>.out` and it exits 0.

The areas:

- `parse`: each template that can't be parsed, and its error's line.
- `render`: escaping against a byte-by-byte escape, at lengths up to 1,000 and with
  each escaped byte at every position of a short string, every integer type
  at its limits, floats, strings of each array kind, and TechEmpower's fortunes page.
- `handlebars`: `cases.txt` rendered with a typed context that holds what
  `context.json` holds. Its golden file is handlebars.js's output, never blessed from
  the package's.
- `types`: a context the package can't read, which must not compile.

### Check against handlebars.js

`test/expected/cases.out` is what handlebars.js 4.7.8 renders for
`test/handlebars/cases.txt` with `context.json`. To check it, or to write it after
adding a case, in a directory outside the repository:

```sh
npm install handlebars@4.7.8
node <repository>/scripts/handlebars.mjs > cases.out
diff cases.out <repository>/test/expected/cases.out
```

A case whose output the package gets wrong is a bug in the package; a case it can't
support doesn't belong in `cases.txt`, but in `test/parse/errors.goose`.

## Continuous integration

GitHub Actions runs `test/run_tests.py` on Linux for a pull request, and
`scripts/test.sh` on Linux, macOS, and Windows for a push to `main`, nightly, and by
hand (`.github/workflows/ci.yml`).

## Benchmark

`bench/fortunes.goose` renders HttpArena's fortunes page, 201 rows, with the package
and with gooseneck, checks that both give the same bytes, and prints each one's median
and best time per page:

```sh
goose build -O2 -o build/fortunes bench/fortunes.goose
build/fortunes 20
```

It imports gooseneck from GitHub at a commit, which the compiler fetches on first use.
Results, with their machine, are in [results](results.md).

## Traps

- On Windows, a checkout with `core.autocrlf` set gives the shell scripts CRLF line
  endings, which `sh` refuses (`: not found`). Clone with `-c core.autocrlf=false`, as
  CI does.
