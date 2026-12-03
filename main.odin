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
// Unimplemented days stay nil and are rejected before dispatch.
MAX_DAY :: 25
SOLVERS := [MAX_DAY + 1]Solver{
	0 = days.day_00,
	1 = days.day_01,
	2 = days.day_02,
}

parse_day :: proc(arg: cstring) -> (int, bool) {
	text := string(arg)
	day, ok := strconv.parse_uint(text, 10)
	if !ok || day > MAX_DAY do return 0, false
	return int(day), true
}

write_output :: proc(output: string) -> bool {
	written, err := os.write_string(os.stdout, output)
	if err != nil || written != len(output) {
		os.write_string(os.stderr, "Failed to write solver output\n")
		return false
	}
	return true
}

write_answers :: proc(part1, part2: int, benchmark: bool) -> bool {
	buf: [128]u8
	n := 0

	n += copy(buf[n:], benchmark ? `{"part_one":` : `{"part1":`)
	n += len(strconv.write_int(buf[n:], i64(part1), 10))
	n += copy(buf[n:], benchmark ? `,"part_two":` : `,"part2":`)
	n += len(strconv.write_int(buf[n:], i64(part2), 10))
	n += copy(buf[n:], "}\n")

	return write_output(string(buf[:n]))
}

run :: proc(args: []cstring) -> bool {
	benchmark := len(args) == 1
	day_arg, path: cstring
	if benchmark {
		// Borrow the NUL-terminated values directly for parsing and open_input.
		day_arg = posix.getenv("AOC_DAY")
		path = posix.getenv("AOC_INPUT")
	} else {
		if len(args) < 3 || args[2] == nil || ([^]u8)(args[2])[0] == 0 {
			os.write_string(os.stderr, "Usage: ./kcen-aoc <day 0..25> <input_file>\n")
			return false
		}
		day_arg, path = args[1], args[2]
	}

	day, valid := parse_day(day_arg)
	if benchmark {
		if !valid || day == 0 {
			os.write_string(os.stderr, "Set AOC_DAY to a day from 1 to 25\n")
			return false
		}
		if SOLVERS[day] == nil {
			if string(posix.getenv("AOC_JSON")) == "true" {
				return write_output("\"not implemented\"\n")
			}
			return write_output("not implemented\n")
		}
		if path == nil || ([^]u8)(path)[0] == 0 {
			os.write_string(os.stderr, "Set AOC_INPUT to the input file path\n")
			return false
		}
	} else if !valid || SOLVERS[day] == nil {
		os.write_string(os.stderr, "Invalid or unimplemented day\n")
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

	part1, part2 := SOLVERS[day](input)
	return write_answers(part1, part2, benchmark)
}

main :: proc() {
	context.allocator = mem.panic_allocator()
	cli_args := runtime.args__.([]cstring)
	if !run(cli_args) do os.exit(1)
}
