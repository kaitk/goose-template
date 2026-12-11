// Strings of each array kind a struct can hold, escaped, and a long one with
// specials at its ends and between runs, against a byte-by-byte escape.
import std;
import template from "../../";

struct Kinds { fixed: u8[..16], frozen: u8[], view: const u8[:] }

fn slow(s: const u8[:]) -> u8[>..] {
    var out: u8[>..] = [];
    for c in s {
        match c {
            '&' => out.append("&amp;"), '<' => out.append("&lt;"), '>' => out.append("&gt;"),
            '"' => out.append("&quot;"), '\'' => out.append("&#x27;"), '`' => out.append("&#x60;"),
            '=' => out.append("&#x3D;"), _ => out.push(c),
        }
    }
    return out;
}

struct Text { s: const u8[:] }

fn main() {
    let t = template::parse("{{fixed}}|{{frozen}}|{{view}}|{{{fixed}}}");
    var out: u8[>..] = [];
    template::render(t, Kinds { fixed: "a<b", frozen: "c&d", view: "e\"f" }, out);
    print(out);

    var long: u8[>..] = [];
    for i in 1000 { long.push("&ab<'\"`=>xyz\xe2\x80\x94"[i % 15]); }
    let page = template::parse("{{s}}");
    for n in [0, 1, 2, 15, 16, 17, 999, 1000] {
        var got: u8[>..] = [];
        template::render(page, Text { s: long[..n] }, got);
        let want = slow(long[..n]);
        print(n, " bytes: ", if got == want { "same" } else { "differs" }, ", ", got.len, " out");
    }
}
