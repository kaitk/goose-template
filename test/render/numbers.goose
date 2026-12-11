// Every integer type, at its limits, and floats, as {{n}} writes them, and as
// #if tests them.
import std;
import template from "../../";

struct Numbers {
    a: i8, b: i16, c: i32, d: i64, e: u8, f: u16, g: u32, h: u64, x: f32, y: f64, z: f64,
}

fn main() {
    let t = template::parse("{{a}} {{b}} {{c}} {{d}} {{e}} {{f}} {{g}} {{h}} {{x}} {{y}} {{z}} {{#if z}}z{{else}}no z{{/if}}");
    var out: u8[>..] = [];
    template::render(t, Numbers {
        a: -128, b: -32768, c: -2147483648, d: -9223372036854775807, e: 255, f: 65535,
        g: 4294967295, h: 18446744073709551615, x: 0.5, y: -2.25, z: 0.0,
    }, out);
    print(out);
}
