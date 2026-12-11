// Renders test/handlebars/cases.txt with handlebars.js and its context.json,
// as test/handlebars/cases.goose prints them, so that the golden file
// test/expected/cases.out can be checked against handlebars.js itself
// (docs/development.md, "Check against handlebars.js"). handlebars comes from
// the node_modules of the directory it runs in.
import { readFileSync } from "node:fs";
import { createRequire } from "node:module";
import { pathToFileURL } from "node:url";

const Handlebars = createRequire(pathToFileURL(process.cwd() + "/"))("handlebars");
const dir = new URL("../test/handlebars/", import.meta.url);
const context = JSON.parse(readFileSync(new URL("context.json", dir), "utf8"));
const cases = readFileSync(new URL("cases.txt", dir), "utf8").split(/^=== (.*)\n/m);
if (Handlebars.VERSION !== "4.7.8") process.stderr.write(`note: handlebars.js ${Handlebars.VERSION}, not 4.7.8\n`);
let out = "";
for (let i = 1; i < cases.length; i += 2) {
    const text = cases[i + 1].replace(/\n$/, "");
    out += `=== ${cases[i]}\n${Handlebars.compile(text)(context)}\n`;
}
process.stdout.write(out);
