// error: cannot pass the payload of fixed-mode Mood by reference to a case of at
// A context's fields are read through const for, which reaches every field: one
// of a type a slot can't read, here an enum, stops the program compiling, even
// though no slot names it.
import std;
import template from "../../";

enum Mood { Calm, Loud }
struct Page { title: const u8[:], mood: Mood }

fn main() {
    let t = template::parse("{{title}}");
    var out: u8[>..] = [];
    template::render(t, Page { title: "x", mood: Mood.Calm }, out);
}
