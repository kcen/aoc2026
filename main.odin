package main

import "aoc"
import "base:runtime"
import "core:mem"
import "core:os"
import "core:strconv"
import "days"

Solver :: proc(data: []u8) -> (int, int)

// Day jump table: index directly by the day number (0 = smoke-test day).
// Unimplemented days stay nil and are rejected before dispatch.
MAX_DAY :: 25
SOLVERS := [MAX_DAY + 1]Solver{
	0 = days.day_00,
	1 = days.day_01,
}

parse_day :: proc(arg: cstring) -> (int, bool) {
	text := string(arg)
	day, ok := strconv.parse_uint(text, 10)
	if !ok || day > MAX_DAY do return 0, false
	return int(day), true
}

write_answers :: proc(part1, part2: int) -> bool {
	buf: [128]u8
	n := 0

	n += copy(buf[n:], `{"part1":`)
	n += len(strconv.write_int(buf[n:], i64(part1), 10))
	n += copy(buf[n:], `,"part2":`)
	n += len(strconv.write_int(buf[n:], i64(part2), 10))
	n += copy(buf[n:], "}\n")

	written, err := os.write(os.stdout, buf[:n])
	return err == nil && written == n
}

run :: proc(args: []cstring) -> bool {
	if len(args) < 3 || args[2] == nil || ([^]u8)(args[2])[0] == 0 {
		os.write_string(os.stderr, "Usage: ./aoc-kcen <day 0..25> <input_file>\n")
		return false
	}

	day, valid := parse_day(args[1])
	if !valid || SOLVERS[day] == nil {
		os.write_string(os.stderr, "Invalid or unimplemented day\n")
		return false
	}

	path := args[2]
	input, ok := aoc.open_input(path)
	if !ok {
		os.write_string(os.stderr, "Could not map input file: ")
		os.write_string(os.stderr, string(path))
		os.write_string(os.stderr, "\n")
		return false
	}
	defer aoc.close_input(input)

	part1, part2 := SOLVERS[day](input)
	if !write_answers(part1, part2) {
		os.write_string(os.stderr, "Failed to write solver answers\n")
		return false
	}
	return true
}

main :: proc() {
	context.allocator = mem.panic_allocator()
	cli_args := runtime.args__.([]cstring)
	if !run(cli_args) do os.exit(1)
}
