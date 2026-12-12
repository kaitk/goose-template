// Handlebars templates: parsed once into text and slots, then rendered from a
// program's own typed values, appended to the caller's buffer. A slot names a
// field of the context struct; the walk to it is specialized for the struct's
// type, so a render converts nothing and allocates nothing.
//
// The syntax is Handlebars' core, as handlebars.js renders it: {{path}}
// escaped, {{{path}}} and {{&path}} raw, {{#if}}, {{#unless}}, and {{#each}}
// with {{else}}, @index, @first, and @last, comments, \{{ for a literal, ~ to
// trim whitespace, and standalone lines. README.md lists what isn't
// supported. The design follows gooseneck (docs/credits.md).
namespace template;

import std;

let TEXT = 0;
let VALUE = 1;
let RAW = 2;
let IF = 3;
let UNLESS = 4;
let EACH = 5;
let ELSE = 6;
// A block's closing tag is END plus the block's kind.
let END = 7;
let COMMENT = -1;

// @index, @first, and @last, in Op.data.
let INDEX = 1;
let FIRST = 2;
let LAST = 3;

// An instruction. TEXT writes source[a..b]; a slot's path is source[a..b],
// with "this" and "./" removed, so "" is the context itself, and its segments
// are separated by '.'. A block's body runs to the ELSE or END at body_end,
// and the block ends before end. An ELSE's end is its block's.
struct Op { kind: i64, a: i64 = 0, b: i64 = 0, data: i64 = 0, body_end: i64 = 0, end: i64 = 0 }

// A parsed template, or the first error, "line <n>: <what>", with no ops.
struct Template { error: u8[], source: u8[], ops: Op[] }

// The loop an #each runs: the element's index, and how many there are.
struct Loop { index: i64 = 0, count: i64 = 0 }

// Parses text, which the template copies.
fn parse(text: const u8[:]) -> Template {
    var ops: Op[>..] = [];
    var open: i64[>..<] = [];
    var pos = 0;
    var scan = 0;
    loop {
        let found = find(text[scan..], "{{");
        guard found >= 0 else { break; }
        let at = scan + found;
        if at > 0 && text[at - 1] == '\\' {
            add_text(ops, pos, at - 1);
            pos = at;
            scan = at + 2;
            continue;
        }
        let triple = at + 2 < text.len && text[at + 2] == '{';
        var p = if triple { at + 3 } else { at + 2 };
        let trim_left = p < text.len && text[p] == '~';
        if trim_left { p++; }
        var kind = VALUE;
        var e = 0;
        var after = 0;
        if !triple && p < text.len && text[p] == '!' {
            let close = if starts_with(text[p..], "!--") { "--}}" } else { "}}" };
            let r = find(text[p..], close);
            guard r >= 0 else { return failed(text, at, "comment never closed"); }
            kind = COMMENT;
            e = p + r;
            after = e + close.len;
        } else {
            let close = if triple { "}}}" } else { "}}" };
            let r = find(text[p..], close);
            guard r >= 0 else { return failed(text, at, "{{ never closed"); }
            e = p + r;
            after = e + close.len;
        }
        let trim_right = e > p && text[e - 1] == '~';
        if trim_right { e--; }
        while p < e && space(text[p]) { p++; }
        while e > p && space(text[e - 1]) { e--; }

        // What the tag is, and its path's span.
        var name_end = p;
        if kind != COMMENT {
            if triple { kind = RAW; }
            else if p < e && text[p] == '&' { kind = RAW; p++; }
            else if p < e && (text[p] == '#' || text[p] == '/') {
                var name_at = p + 1;
                while name_at < e && space(text[name_at]) { name_at++; }
                name_end = name_at;
                while name_end < e && !space(text[name_end]) { name_end++; }
                let name = text[name_at..name_end];
                kind = if name == "if" { IF } else if name == "unless" { UNLESS }
                    else if name == "each" { EACH }
                    else { return failed(text, at, str("unknown block ", text[p..name_end], ": only #if, #unless, and #each are supported")); };
                if text[p] == '/' {
                    guard name_end == e else { return failed(text, at, str("{{", text[p..name_end], "}} takes nothing more")); }
                    kind = END + kind;
                }
                p = name_end;
                while p < e && space(text[p]) { p++; }
            } else if p < e && text[p] == '>' {
                return failed(text, at, "partials aren't supported");
            } else if text[p..e] == "else" || text[p..e] == "^" {
                kind = ELSE;
                p = e;
            } else if starts_with(text[p..e], "else ") {
                return failed(text, at, "{{else if}} chains aren't supported: nest an {{#if}}");
            } else if p < e && text[p] == '^' {
                return failed(text, at, "inverted sections ({{^name}}) aren't supported: use {{#unless}}");
            }
        }

        // A block tag, else, or comment alone on its line takes the line with it.
        let standalone = kind != VALUE && kind != RAW;
        var text_end = at;
        var next = after;
        if trim_left { while text_end > pos && white(text[text_end - 1]) { text_end--; } }
        if standalone {
            var ls = at;
            while ls > pos && (text[ls - 1] == ' ' || text[ls - 1] == '\t') { ls--; }
            var le = after;
            while le < text.len && (text[le] == ' ' || text[le] == '\t') { le++; }
            if le < text.len && text[le] == '\r' { le++; }
            let line_start = ls == 0 || text[ls - 1] == '\n';
            let line_end = le == text.len || text[le] == '\n';
            if line_start && line_end && ls >= pos {
                if !trim_left { text_end = ls; }
                next = if le < text.len { le + 1 } else { le };
            }
        }
        if trim_right { while next < text.len && white(text[next]) { next++; } }
        add_text(ops, pos, text_end);
        pos = next;
        scan = next;

        if kind == COMMENT { continue; }
        var data = 0;
        if kind != ELSE && kind <= END {
            guard p < e else { return failed(text, at, "a tag needs a value"); }
            if text[p] == '@' {
                let v = text[p..e];
                data = if v == "@index" { INDEX } else if v == "@first" { FIRST } else if v == "@last" { LAST }
                    else { return failed(text, at, str("unknown data variable ", v)); };
            } else {
                if text[p..e] == "this" || text[p..e] == "." { p = e; }
                else if starts_with(text[p..e], "this.") { p += 5; }
                else if starts_with(text[p..e], "./") { p += 2; }
                let why = path_error(text[p..e]);
                guard why.len == 0 else { return failed(text, at, why); }
            }
        }
        if kind > END {
            guard open.len > 0 else { return failed(text, at, str("{{/", kind_name(kind - END), "}} closes nothing")); }
            let top = open.pop();
            guard ops[top].kind == kind - END else {
                return failed(text, at, str("{{/", kind_name(kind - END), "}} closes {{#", kind_name(ops[top].kind), "}} from line ", line_of(text, ops[top].a)));
            }
            let end = ops.len + 1;
            if ops[top].body_end == 0 { ops[top].body_end = ops.len; } else { ops[ops[top].body_end].end = end; }
            ops[top].end = end;
            ops.push(Op { kind: END });
        } else if kind == ELSE {
            guard open.len > 0 else { return failed(text, at, "{{else}} outside a block"); }
            let top = open[open.len - 1];
            guard ops[top].body_end == 0 else { return failed(text, at, "a second {{else}} in one block"); }
            ops[top].body_end = ops.len;
            ops.push(Op { kind: ELSE });
        } else {
            if kind != VALUE && kind != RAW { open.push(ops.len); }
            ops.push(Op { kind: kind, a: p, b: e, data: data });
        }
    }
    add_text(ops, pos, text.len);
    if open.len > 0 {
        let top = open[open.len - 1];
        return failed(text, ops[top].a, str("{{#", kind_name(ops[top].kind), "}} never closed"));
    }
    return Template { error: "", source: text, ops: ops };
}

fn add_text(ops: Op[>..]&, a: i64, b: i64) { if b > a { ops.push(Op { kind: TEXT, a: a, b: b }); } }

fn failed(text: const u8[:], at: i64, what: const u8[:]) -> Template {
    Template { error: str("line ", line_of(text, at), ": ", what), source: "", ops: [] }
}

fn line_of(text: const u8[:], at: i64) -> i64 {
    var n = 1;
    for c in text[..at] { if c == '\n' { n++; } }
    return n;
}

fn space(c: u8) -> bool { c == ' ' || c == '\t' }

fn white(c: u8) -> bool { c == ' ' || c == '\t' || c == '\n' || c == '\r' }

fn kind_name(kind: i64) -> const u8[:] {
    match kind { IF => "if", UNLESS => "unless", _ => "each" }
}

// Why a path can't be read, or "" where it can: segments of letters, digits,
// and '_', as a Goose field's name is.
fn path_error(p: const u8[:]) -> const u8[:] {
    if starts_with(p, "../") || p == ".." { return "parent paths (../) aren't supported"; }
    var seg = 0;
    for c in p {
        if c == '.' {
            if seg == 0 { return "an empty path segment"; }
            seg = 0;
        } else if (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || (c >= '0' && c <= '9') || c == '_' {
            seg++;
        } else if space(c) || c == '\n' {
            return "helpers and block parameters aren't supported";
        } else {
            return "a path holds only letters, digits, '_', and '.'";
        }
    }
    if p.len > 0 && seg == 0 { return "an empty path segment"; }
    return "";
}

// Appends t rendered with v as its context. A template that failed to parse
// renders nothing.
fn render(t: const Template&, v, out: u8[>..]&) {
    let r = View { source: t.source, ops: t.ops };
    section(r, 0, r.ops.len, v, out, Loop { .. });
}

// A template's parts as slices, read once per render: a Template's source and
// ops are variable-length members, whose sizes each read of them decodes.
struct View { source: const u8[:], ops: const Op[:] }

fn section(r: const View&, from: i64, to: i64, v, out: u8[>..]&, lp: Loop) {
    var i = from;
    while i < to {
        let op .= r.ops[i];
        match op.kind {
            TEXT => out.append(r.source[op.a..op.b]),
            VALUE, RAW => slot(r, i, v, out, lp),
            IF => if !slot(r, i, v, out, lp) { i = op.body_end + 1; continue; },
            UNLESS => if slot(r, i, v, out, lp) { i = op.body_end + 1; continue; },
            EACH => {
                i = if slot(r, i, v, out, lp) { op.end } else { op.body_end + 1 };
                continue;
            },
            ELSE => { i = op.end; continue; },
            _ => {},
        }
        i++;
    }
}

// Runs op i on its value: writes a VALUE or RAW, and runs an EACH's body for
// each element. Returns whether the value is truthy, as Handlebars has it: false,
// 0, "", an empty list, and a missing field aren't. Outside an #each, a data
// variable is missing.
fn slot(r: const View&, i: i64, v, out: u8[>..]&, lp: Loop) -> bool {
    let op .= r.ops[i];
    if op.data != 0 && lp.count == 0 { return false; }
    match op.data {
        INDEX => number(op.kind, lp.index, out),
        FIRST => boolean(op.kind, lp.index == 0, out),
        LAST => boolean(op.kind, lp.index == lp.count - 1, out),
        _ => at(r, i, v, r.source[op.a..op.b], out, lp, RANK),
    }
}

// at finds the value path names in v and runs op i on it. One overload per
// kind of value; rank is an i32 in each but the struct's catch-all, whose f64
// makes it overload resolution's last resort (§7.1). One per integer type,
// since a widening between integer types would tie with it. A struct writes
// nothing, and is truthy but for #each. RANK is typed: a literal there makes
// the integer overloads tie (docs/goose-findings.md).
let RANK: i32 = 0;

fn at<T>(r: const View&, i: i64, v: const T&, path: const u8[:], out: u8[>..]&, lp: Loop, rank: f64) -> bool {
    if path.len == 0 { return r.ops[i].kind != EACH; }
    // Each name is matched as the path's first segment in place, so the path
    // isn't scanned for its '.' first. Not `return at(...)` in the arm: Goose
    // keeps a call in an arm that returns out of line, as a cold path, and
    // this is the render's hot one.
    var found = false;
    var yes = false;
    const for <N, A> in fields<T> {
        if !found && path.len >= N.len && path[..N.len] == N && (path.len == N.len || path[N.len] == '.') {
            found = true;
            let rest = if path.len == N.len { path[path.len..] } else { path[N.len + 1..] };
            yes = at(r, i, v.A, rest, out, lp, RANK);
        }
    }
    return yes;
}

fn at<E>(r: const View&, i: i64, v: const E[:], path: const u8[:], out: u8[>..]&, lp: Loop, rank: i32) -> bool {
    path.len == 0 && elements(r, i, v, out)
}

// A u8 slice is a string; a slice of anything else, a list.
fn elements(r: const View&, i: i64, v: const u8[:], out: u8[>..]&) -> bool {
    let kind = r.ops[i].kind;
    match kind {
        VALUE => escape(out, v),
        RAW => out.append(v),
        _ => {},
    }
    return v.len > 0 && kind != EACH;
}

fn elements<E>(r: const View&, i: i64, v: const E[:], out: u8[>..]&) -> bool {
    let op .= r.ops[i];
    if op.kind == EACH {
        for e, k in v { section(r, i + 1, op.body_end, e, out, Loop { index: k, count: v.len }); }
    }
    return v.len > 0;
}

fn at(r: const View&, i: i64, v: bool, path: const u8[:], out: u8[>..]&, lp: Loop, rank: i32) -> bool { path.len == 0 && boolean(r.ops[i].kind, v, out) }
fn at(r: const View&, i: i64, v: i8, path: const u8[:], out: u8[>..]&, lp: Loop, rank: i32) -> bool { path.len == 0 && number(r.ops[i].kind, v, out) }
fn at(r: const View&, i: i64, v: i16, path: const u8[:], out: u8[>..]&, lp: Loop, rank: i32) -> bool { path.len == 0 && number(r.ops[i].kind, v, out) }
fn at(r: const View&, i: i64, v: i32, path: const u8[:], out: u8[>..]&, lp: Loop, rank: i32) -> bool { path.len == 0 && number(r.ops[i].kind, v, out) }
fn at(r: const View&, i: i64, v: i64, path: const u8[:], out: u8[>..]&, lp: Loop, rank: i32) -> bool { path.len == 0 && number(r.ops[i].kind, v, out) }
fn at(r: const View&, i: i64, v: u8, path: const u8[:], out: u8[>..]&, lp: Loop, rank: i32) -> bool { path.len == 0 && number(r.ops[i].kind, v, out) }
fn at(r: const View&, i: i64, v: u16, path: const u8[:], out: u8[>..]&, lp: Loop, rank: i32) -> bool { path.len == 0 && number(r.ops[i].kind, v, out) }
fn at(r: const View&, i: i64, v: u32, path: const u8[:], out: u8[>..]&, lp: Loop, rank: i32) -> bool { path.len == 0 && number(r.ops[i].kind, v, out) }
fn at(r: const View&, i: i64, v: u64, path: const u8[:], out: u8[>..]&, lp: Loop, rank: i32) -> bool { path.len == 0 && number(r.ops[i].kind, v, out) }
fn at(r: const View&, i: i64, v: f32, path: const u8[:], out: u8[>..]&, lp: Loop, rank: i32) -> bool { path.len == 0 && decimal(r.ops[i].kind, v, out) }
fn at(r: const View&, i: i64, v: f64, path: const u8[:], out: u8[>..]&, lp: Loop, rank: i32) -> bool { path.len == 0 && decimal(r.ops[i].kind, v, out) }

// A number's text has nothing to escape.
fn number(kind: i64, v, out: u8[>..]&) -> bool {
    if kind == VALUE || kind == RAW { format(out, v); }
    return v != 0 && kind != EACH;
}

// A whole float as JavaScript writes it, 2 for 2.0, below 2^53.
fn decimal(kind: i64, v: f64, out: u8[>..]&) -> bool {
    if v > -9007199254740992.0 && v < 9007199254740992.0 {
        let whole = v as! i64;
        if whole == v { return number(kind, whole, out); }
    }
    return number(kind, v, out);
}

fn boolean(kind: i64, v: bool, out: u8[>..]&) -> bool {
    if kind == VALUE || kind == RAW { out.append(if v { "true" } else { "false" }); }
    return v && kind != EACH;
}

let ESCAPED = byte_set("&<>\"'`=");

// Appends s with &, <, >, ", ', `, and = as handlebars.js writes them, the
// stretches between them copied whole.
fn escape(out: u8[>..]&, s: const u8[:]) {
    var run = 0;
    loop {
        let k = find_any(s[run..], ESCAPED);
        guard k >= 0 else { break; }
        let at = run + k;
        out.append(s[run..at]);
        out.append(match s[at] {
            '&' => "&amp;", '<' => "&lt;", '>' => "&gt;", '"' => "&quot;", '\'' => "&#x27;", '`' => "&#x60;", _ => "&#x3D;",
        });
        run = at + 1;
    }
    out.append(s[run..]);
}
