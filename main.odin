package main

import "aoc"
import "base:runtime"
import "core:mem"
import "core:os"
import "core:strconv"
import "core:sys/posix"
import "days"

Solver :: proc(data: []u8) -> (int, int)

// Day jump table: index directly by the day number (0 = smoke-test day).
// A nil entry marks an unimplemented day.
MAX_DAY :: 25
SOLVERS := [MAX_DAY + 1]Solver {
    0 = days.day_00,
    1 = days.day_01,
    2 = days.day_02,
    3 = days.day_03,
    4 = days.day_04,
    5 = days.day_05,
}

write_output :: proc(output: string) -> bool {
    written, err := os.write_string(os.stdout, output)
    if err != nil || written != len(output) {
        os.write_string(os.stderr, "Failed to write solver output\n")
        return false
    }
    return true
}

write_answers :: proc(part1, part2: int) -> bool {
    buf: [128]u8
    n := 0

    n += copy(buf[n:], `{"part_one":`)
    n += len(strconv.write_int(buf[n:], i64(part1), 10))
    n += copy(buf[n:], `,"part_two":`)
    n += len(strconv.write_int(buf[n:], i64(part2), 10))
    n += copy(buf[n:], "}\n")

    return write_output(string(buf[:n]))
}

run :: proc(args: []cstring) -> bool {
    day_arg, path: cstring
    first_day: uint = 1
    switch len(args) {
    case 0, 1:
        day_arg = posix.getenv("AOC_DAY")
        path = posix.getenv("AOC_INPUT")
    case 2:
        os.write_string(os.stderr, "Usage: ./kcen-aoc <day 0..25> <input_file>\n")
        return false
    case:
        day_arg, path = args[1], args[2]
        first_day = 0 // The local CLI also accepts the smoke-test day.
    }

    day, valid := strconv.parse_uint(string(day_arg), 10)
    if !valid || day < first_day || day > MAX_DAY {
        os.write_string(
            os.stderr,
            "Invalid day; supply AOC_DAY or pass a day as the first argument\n",
        )
        return false
    }
    solver := SOLVERS[day]
    if solver == nil {
        json := string(posix.getenv("AOC_JSON")) == "true"
        return write_output(json ? "\"not implemented\"\n" : "not implemented\n")
    }
    if path == nil || ([^]u8)(path)[0] == 0 {
        os.write_string(
            os.stderr,
            "Missing input path; supply AOC_INPUT or pass a file as the second argument\n",
        )
        return false
    }

    input, ok := aoc.open_input(path)
    if !ok {
        os.write_string(os.stderr, "Could not map input file: ")
        os.write_string(os.stderr, string(path))
        os.write_string(os.stderr, "\n")
        return false
    }
    defer aoc.close_input(input)

    part1, part2 := solver(input)
    return write_answers(part1, part2)
}

main :: proc() {
    context.allocator = mem.panic_allocator()
    cli_args := runtime.args__.([]cstring)
    if !run(cli_args) do os.exit(1)
}
