package aoc

import "core:fmt"

@(private)
YELL_ENABLED :: #config(AOC_YELL, ODIN_DEBUG)

// Print a formatted line to stderr in debug builds or with -define:AOC_YELL=true.
@(disabled = !YELL_ENABLED)
yell :: proc(format: string, args: ..any) {
    fmt.eprintfln(format, ..args)
}

// Dump a value with its caller expression, type, and source location.
@(disabled = !YELL_ENABLED)
inspect :: proc(value: any, expression := #caller_expression(value), loc := #caller_location) {
    yell("%s:%d:%d: %s (%T) = %#v", loc.file_path, loc.line, loc.column, expression, value, value)
}
