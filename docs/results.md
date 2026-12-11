# Results

Each machine's latest run of `bench/fortunes.goose` ([development](development.md#benchmark)):
HttpArena's fortunes page, 201 rows, 24,949 bytes, rendered by the package and by
gooseneck, with the same bytes from both.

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
