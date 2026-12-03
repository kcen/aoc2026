package aoc

import "core:strings"

// lines returns one string per line. It preserves empty lines and accepts LF,
// CRLF, and a final unterminated line. A final newline does not add a row.
// The slice uses context.allocator; its strings borrow input.
lines :: proc(input: []u8) -> []string {
    if len(input) == 0 do return nil
    text := strings.trim_suffix(string(input), "\n")
    return strings.split_lines(text) or_else panic("Could not allocate input lines")
}

// ints extracts signed decimal integers into a slice using context.allocator.
// Separators, including newlines, are skipped. Values must fit in int.
ints :: proc(input: []u8) -> []int {
    s := scanner_init(input)
    values := make([dynamic]int) or_else panic("Could not allocate input integers")
    for {
        value, ok := scan_integer(&s, int, true)
        if !ok do break
        if _, err := append(&values, value); err != nil do panic("Could not grow input integers")
    }
    return values[:]
}

// int_rows extracts integers separately from each line. Rows can have different
// lengths, and blank lines become empty slices. Uses context.allocator.
int_rows :: proc(input: []u8) -> [][]int {
    text_rows := lines(input)
    defer delete(text_rows)
    rows := make([][]int, len(text_rows)) or_else panic("Could not allocate integer rows")
    for row, i in text_rows {
        rows[i] = ints(transmute([]u8)row)
    }
    return rows
}

// field_rows splits each line on whitespace by default, or on the exact
// separator if supplied. Exact separators preserve empty fields; empty lines
// always become empty rows. Slices use context.allocator; strings borrow input.
field_rows :: proc(input: []u8, separator := "") -> [][]string {
    text_rows := lines(input)
    defer delete(text_rows)
    rows := make([][]string, len(text_rows)) or_else panic("Could not allocate field rows")
    for row, i in text_rows {
        if row == "" do continue
        if separator == "" {
            rows[i] = strings.fields(row) or_else panic("Could not allocate input fields")
        } else {
            rows[i] =
                strings.split(row, separator) or_else panic("Could not allocate input fields")
        }
    }
    return rows
}
