# Results

Each machine's latest run of `bench/fortunes.goose` ([development](development.md#benchmark)):
HttpArena's fortunes page, 201 rows, 24,949 bytes, rendered by the package and by
gooseneck, with the same bytes from both.

## AMD Ryzen 7 5800X3D, Linux in WSL2

2026-12-12. Ubuntu 26.04 in WSL2 (kernel 6.18.58.1), Goose `v2026.6`, gcc 15.2,
`goose build -O2`, pinned to one CPU with `taskset -c 2`, nothing else measuring.
Three runs of each, alternated; each run is the median of 20 runs of 1,000 pages.
Before is `96343ec`, after is the commit that escapes with `find_any` (task 001).

| Engine | Per page, median of each run | Best |
|---|---:|---:|
| goose-template, before | 13.96 / 13.92 / 13.84 µs | 13.45 µs |
| goose-template, after | 7.25 / 7.26 / 7.27 µs | 7.08 µs |
| gooseneck at `51534fb` | 68.6 / 68.6 / 68.8 µs (beside before) | 67.4 µs |

Instructions per page, from `perf stat -e instructions:u` over a program that renders
the same page into one buffer, cleared between pages: the count at 2,200 pages less
the count at 200, over 2,000. Three runs of each gave the same count to the
instruction.

| Version | User instructions per page |
|---|---:|
| before | 266,430 |
| escape with `find_any` | 187,371 |
| and ops read once per render, by reference | 152,478 |
| and names matched without scanning the path (after) | 141,984 |
| escape with an 8-byte SWAR test instead of `find_any` | 244,552 |

In HttpArena's fortunes profile, through Plod's entry (plod `ccbf4b5d`, HttpArena
`98399a03`, 1,024 connections, the server on CPUs 0-3, Postgres on 4-11, gcannon on
12-15, one 5 s run per harness call, alternated, three each), with the entry's
goose-template import pointed at `v0.0.1` or at the after commit:

| goose-template | User instructions per request (`perf stat`, CPUs 0-3) | Requests per second |
|---|---:|---:|
| `v0.0.1` | 467,792-468,744 | 43,010-43,800 |
| after | 313,427-313,702 | 55,200-55,680 |

## AMD Ryzen 7 PRO 6850U, Linux in WSL2

2026-12-11. Ubuntu 26.04 in WSL2 (kernel 6.18.58.1), Goose `v2026.6`, gcc 15, `goose
build -O2`, pinned to one CPU with `taskset -c 2`, nothing else running. Three runs of
each, alternated; each run is the median of 20 runs of 1,000 pages.

| Engine | Per page, median of each run | Best |
|---|---:|---:|
| goose-template | 13.96 / 13.89 / 13.93 µs | 13.70 µs |
| gooseneck at `51534fb` | 73.9 / 73.6 / 70.1 µs | 68.1 µs |

goose-template is about 5.1 times as fast. Before the field lookup stopped returning
from inside its `const for` arm, which Goose compiles as a cold call kept out of line
(`template.goose`, `at`), it took 20.8 / 21.8 / 21.4 µs a page: the change saves a
third.
