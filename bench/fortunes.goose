// Times HttpArena's fortunes page, rendered by the package and by gooseneck,
// which the package follows (docs/credits.md): 201 rows, HttpArena's 200 and
// the one its profile adds at request time, sorted by their bytes, into
// fortunes.hbs. Both renders must give the same bytes.
//
//   bench RUNS
//
// Prints, for each engine, the median and best nanoseconds a page took over
// RUNS runs of 1,000 pages, one line each, space-separated.
import std;
import os;
import template from "../";
import gooseneck from "github.com/paulosuzart/gooseneck@51534fb65fdae2af6d99a0988760d5d7a962bdc0";

struct Fortune { id: i64, message: const u8[:] }
struct FortunesPage { fortunes: const Fortune[:] }

let PAGES = 1000;

// HttpArena's rows (data/pgdb-seed.sql): TechEmpower's 12, then 188 adages,
// each with &, ', ", or an em-dash.
fn rows(text: u8[>..]&, at: i64[>..]&) {
    let fixed = [
        "fortune: No such file or directory",
        "A computer scientist is someone who fixes things that aren't broken.",
        "After enough decimal places, nobody gives a damn.",
        "A bad random number generator: 1, 1, 1, 1, 1, 4.33e+67, 1, 1, 1",
        "A computer program does what you tell it to do, not what you want it to do.",
        "Emacs is a nice operating system, but I prefer UNIX. — Tom Christaensen",
        "Any program that runs right is obsolete.",
        "A list is only as strong as its weakest link. — Donald Knuth",
        "Feature: A bug with seniority.",
        "Computers make very fast, very accurate mistakes.",
        "<script>alert(\"This should not be displayed in a browser alert box.\");</script>",
        "フレームワークのベンチマーク",
    ];
    let adages = [
        "\"Premature optimization is the root of all evil.\" — D. Knuth",
        "There are 10 kinds of people: those who understand binary & those who don't.",
        "Walking on water & developing from a spec are easy if both are frozen — E. Berard",
        "In theory there is no difference between theory & practice. In practice there is.",
        "\"It's not a bug, it's an undocumented feature.\" — anonymous",
        "The cheapest, fastest & most reliable components are those that aren't there.",
        "Programs must be written for people to read & only incidentally for machines to execute.",
    ];
    for m in fixed { text.append(m); at.push(text.len); }
    for g in 13..201 {
        format(text, "Adage #", g, ": ", adages[g % 7]);
        at.push(text.len);
    }
}

fn median(xs: f64[>..]&) -> f64 {
    sort(xs) { a, b => a < b };
    return xs[xs.len / 2];
}

fn main() {
    let a = args();
    guard a.len == 2 else { write_stderr("usage: bench RUNS\n"); exit(2); }
    let runs, ok = parse_int(a[1]);
    guard ok && runs > 0 else { write_stderr("bad RUNS\n"); exit(2); }

    var text: u8[>..] = [];
    var ends: i64[>..] = [];
    rows(text, ends);
    var list: Fortune[>..] = [];
    var from = 0;
    for end, i in ends {
        list.push(Fortune { id: i + 1, message: text[from..end] });
        from = end;
    }
    list.push(Fortune { id: 0, message: "Additional fortune added at request time." });
    sort(list) { a, b => compare(a.message, b.message) < 0 };
    let page = FortunesPage { fortunes: list };

    let source = embed_file("fortunes.hbs");
    let mine = template::parse(source);
    let theirs = gooseneck::get_engine(source);
    guard mine.error.len == 0 && theirs.error.len == 0 else { abort("fortunes.hbs doesn't parse"); }

    var a1: u8[>..] = [];
    template::render(mine, page, a1);
    var b1: u8[>..] = [];
    let nodes, err = gooseneck::render_into(theirs, page, b1);
    guard err.len == 0 && a1 == b1 else { abort("the engines' pages differ"); }

    var sink = 0;
    var mine_ns: f64[>..] = [];
    var theirs_ns: f64[>..] = [];
    for r in runs {
        var t = clock_ns();
        for p in PAGES {
            var out: u8[>..] = [];
            template::render(mine, page, out);
            sink += out.len;
        }
        mine_ns.push((clock_ns() - t) / PAGES as f64);
        t = clock_ns();
        for p in PAGES {
            var out: u8[>..] = [];
            let n, e = gooseneck::render_into(theirs, page, out);
            sink += out.len;
        }
        theirs_ns.push((clock_ns() - t) / PAGES as f64);
    }
    print("goose-template ", median(mine_ns), " ", min(mine_ns), " bytes ", a1.len);
    print("gooseneck ", median(theirs_ns), " ", min(theirs_ns), " sink ", sink);
}
