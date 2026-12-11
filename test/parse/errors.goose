// Each template that can't be parsed, and its error, which names the line.
import std;
import template from "../../";

fn show(text: const u8[:]) {
    let t = template::parse(text);
    print(t.error, " (", t.ops.len, " ops)");
}

fn main() {
    show("a\n{{b");
    show("a\n\n{{! comment");
    show("{{!-- comment }}");
    show("{{{html}}");
    show("{{#each a}}\n{{#if b}}\n{{/each}}\n{{/if}}");
    show("x\n{{/if}}");
    show("{{#if a}}\n{{#each b}}\nx");
    show("{{else}}");
    show("{{#if a}}x{{else}}y{{else}}z{{/if}}");
    show("{{#if a}}x{{else if b}}y{{/if}}");
    show("{{#with a}}x{{/with}}");
    show("{{#if a}}x{{/if b}}");
    show("{{^a}}x{{/a}}");
    show("{{> header}}");
    show("{{lower name}}");
    show("{{#each items as |item|}}x{{/each}}");
    show("{{../name}}");
    show("{{a..b}}");
    show("{{a.}}");
    show("{{a-b}}");
    show("{{@key}}");
    show("{{}}");
    show("{{#if}}x{{/if}}");
    // What parses: the ops it gives.
    show("");
    show("text only");
    show("{{#if a}}{{b}}{{else}}{{{c}}}{{/if}}");
}
