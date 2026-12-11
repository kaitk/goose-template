// Each template of cases.txt rendered with the context of context.json, built
// here as typed values. test/expected/cases.out is what handlebars.js 4.7.8
// renders for them (scripts/handlebars.mjs).
import std;
import template from "../../";

struct Item { id: i64, name: const u8[:], tags: const (const u8[:])[:] }
struct Address { city: const u8[:] }
struct Person { name: const u8[:], address: Address }
struct Context {
    title: const u8[:], html: const u8[:], specials: const (const u8[:])[:], plain: const u8[:],
    empty: const u8[:], zero: i64, n: i32, neg: i64, ratio: f64, yes: bool, no: bool,
    names: const (const u8[:])[:], none: const (const u8[:])[:], items: const Item[:], owner: Person,
}

fn main() {
    let specials: (const u8[:])[7] = ["&", "<", ">", "\"", "'", "`", "="];
    let names: (const u8[:])[3] = ["ann", "bob", "cy"];
    let none: (const u8[:])[0] = [];
    let xy: (const u8[:])[2] = ["x", "y"];
    let z: (const u8[:])[1] = ["z"];
    let items: Item[3] = [
        Item { id: 1, name: "a<b", tags: xy },
        Item { id: 2, name: "c&d", tags: none },
        Item { id: 3, name: "e", tags: z },
    ];
    let cx = Context {
        title: "Fortunes & more", html: "<b class=\"x\">'a' & `b`</b>", specials: specials,
        plain: "no specials here, only text — and UTF-8", empty: "", zero: 0, n: 42, neg: -7,
        ratio: 1.5, yes: true, no: false, names: names, none: none, items: items,
        owner: Person { name: "Ada", address: Address { city: "London" } },
    };
    let cases = embed_file("cases.txt");
    var at = 0;
    while at < cases.len {
        let name_end = at + find(cases[at..], "\n");
        let next = find(cases[name_end..], "\n=== ");
        let end = if next < 0 { cases.len } else { name_end + next + 1 };
        let text = cases[name_end + 1..end - 1];
        let t = template::parse(text);
        var out: u8[>..] = [];
        template::render(t, cx, out);
        print(cases[at..name_end]);
        print(t.error, out);
        at = end;
    }
}
