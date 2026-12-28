# Lists the mutants of one Blood file, one per line: file, line, column, length, replacement, original
# (tab-separated). Skips comments, strings, attributes, and the bodies of `test` blocks and
# `bench_*` functions. Relies on the house style: a binary operator has a space on both sides.

BEGIN {
    split("== != != == < <= <= < > >= >= > + - - + * / / * % * && || || && += -= -= += *= /= /= *=", p, " ")
    for (i = 1; i in p; i += 2) swap[p[i]] = p[i + 1]
}

function emit(col, len, new) {
    print file "\t" NR "\t" col "\t" len "\t" new "\t" substr($0, col, len)
}

# A number changes by one: in its last digit, or for a decimal fraction in its whole part.
function mutate_number(col, token,    digits, at, d) {
    digits = token
    if (token ~ /^0[xb]/) {
        match(token, /^0[xb][0-9a-fA-F_]*/)
        # A type suffix such as u64 isn't part of the digits (`u` and `i` aren't hex digits).
        digits = substr(token, 1, RLENGTH)
    } else {
        match(token, /^[0-9][0-9_]*/)
        digits = substr(token, 1, RLENGTH)
    }
    at = length(digits)
    while (substr(digits, at, 1) == "_") at--
    d = substr(digits, at, 1)
    if (d !~ /[0-9]/ || (token ~ /^0b/ && d == "1")) d = "0"
    else if (d == "9") d = "8"
    else d = d + 1
    emit(col, length(token), substr(token, 1, at - 1) d substr(token, at + 1))
}

{
    n = length($0)
    # A test or benchmark body: skip until its braces close.
    if (!skipping && $0 ~ /^[ \t]*((@[a-z_]+(\([^)]*\))?[ \t]+)*)(test[ \t]+"|(pub[ \t]+)?fn[ \t]+bench_)/) {
        skipping = 1; opened = 0; depth = 0
    }
    i = 1
    while (i <= n) {
        c = substr($0, i, 1)
        rest = substr($0, i)

        if (raw) {
            at = index(rest, "\"#")
            if (!at) break
            raw = 0; i += at + 1; continue
        }
        if (substr(rest, 1, 2) == "//") break
        if (rest ~ /^r#"/) { raw = 1; i += 3; continue }
        if (c == "\"") {
            i++; inner = 0
            while (i <= n) {
                c = substr($0, i, 1)
                if (c == "\\") { i += 2; continue }
                if (substr($0, i, 2) == "${") { inner++; i += 2; continue }
                if (inner && c == "{") inner++
                if (inner && c == "}") inner--
                i++
                if (!inner && c == "\"") break
            }
            continue
        }
        if (match(rest, /^'(\\[^']+|\\'|[^'\\]+)'/)) { i += RLENGTH; continue }

        if (skipping) {
            if (c == "{") { depth++; opened = 1 }
            if (c == "}") { depth--; if (opened && depth == 0) skipping = 0 }
            i++; continue
        }

        if (c == "@" && match(rest, /^@[a-z_]+(\([^)]*\))?/)) { i += RLENGTH; continue }
        if (match(rest, /^[A-Za-z_][A-Za-z0-9_]*/)) {
            word = substr(rest, 1, RLENGTH)
            if (word == "true") emit(i, 4, "false")
            if (word == "false") emit(i, 5, "true")
            i += RLENGTH; continue
        }
        if (match(rest, /^(0[xb][0-9a-fA-F_]+([iu][0-9a-z]+)?|[0-9][0-9_]*(\.[0-9][0-9_]*)?([eE][-+]?[0-9]+)?([iuf][0-9a-z]+)?)/)) {
            len = RLENGTH
            # `pair.0` is a field, not a number.
            if (!(i > 1 && substr($0, i - 1, 1) == "." && substr($0, i - 2, 1) != "."))
                mutate_number(i, substr(rest, 1, len))
            i += len; continue
        }
        if (match(rest, /^[-+*\/%<>=!&|^.]+/)) {
            len = RLENGTH
            op = substr(rest, 1, len)
            after = substr($0, i + len, 1)
            if ((op in swap) && (i == 1 || substr($0, i - 1, 1) == " ") && (after == " " || after == ""))
                emit(i, len, swap[op])
            i += len; continue
        }
        i++
    }
}
