// TechEmpower's fortunes page: its 12 rows and the one added at request time,
// sorted by their bytes, in the template HttpArena's plod entry uses. Row 11's
// <script> must come out escaped.
import std;
import template from "../../";

struct Fortune { id: i64, message: const u8[:] }
struct FortunesPage { fortunes: const Fortune[:] }

fn main() {
    let t = template::parse(embed_file("fortunes.hbs"));
    var list: Fortune[>..] = [];
    list.push(Fortune { id: 1, message: "fortune: No such file or directory" });
    list.push(Fortune { id: 2, message: "A computer scientist is someone who fixes things that aren't broken." });
    list.push(Fortune { id: 3, message: "After enough decimal places, nobody gives a damn." });
    list.push(Fortune { id: 4, message: "A bad random number generator: 1, 1, 1, 1, 1, 4.33e+67, 1, 1, 1" });
    list.push(Fortune { id: 5, message: "A computer program does what you tell it to do, not what you want it to do." });
    list.push(Fortune { id: 6, message: "Emacs is a nice operating system, but I prefer UNIX. — Tom Christaensen" });
    list.push(Fortune { id: 7, message: "Any program that runs right is obsolete." });
    list.push(Fortune { id: 8, message: "A list is only as strong as its weakest link. — Donald Knuth" });
    list.push(Fortune { id: 9, message: "Feature: A bug with seniority." });
    list.push(Fortune { id: 10, message: "Computers make very fast, very accurate mistakes." });
    list.push(Fortune { id: 11, message: "<script>alert(\"This should not be displayed in a browser alert box.\");</script>" });
    list.push(Fortune { id: 12, message: "フレームワークのベンチマーク" });
    list.push(Fortune { id: 0, message: "Additional fortune added at request time." });
    sort(list) { a, b => compare(a.message, b.message) < 0 };
    var out: u8[>..] = [];
    template::render(t, FortunesPage { fortunes: list }, out);
    print(out);
}
