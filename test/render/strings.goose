// Strings of each array kind a struct can hold, escaped, and against a
// byte-by-byte escape: a long one with specials at its ends and between runs,
// and short ones with a special at each position.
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

    // Each escaped byte, and each byte that is one of them with its top bit
    // set, at every position of a plain string of 1 to 40 bytes: alone, beside
    // a second one, and with a second at the end.
    for c in "&<>\"'`=\xa6\xbc\xbd\xbe\xa2\xa7\xe0" {
        var tried = 0;
        var differ = 0;
        for n in 1..41 {
            for p in n {
                for second in [p, p + 1, n - 1] {
                    var s: u8[>..] = [];
                    for k in n { s.push('a'); }
                    s[p] = c;
                    if second < n { s[second] = c; }
                    var got: u8[>..] = [];
                    template::render(page, Text { s: s }, got);
                    tried++;
                    if got != slow(s) { differ++; }
                }
            }
        }
        print("byte ", c, ": ", tried, " strings, ", differ, " differ");
    }
}
