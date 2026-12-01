package main

import "aoc"
import "core:mem"
import "core:os"
import "core:strconv"
import "core:strings"
import "core:testing"

// Record each accepted answer as you solve it. Omit unsolved parts; zero is
// a valid answer. Pass the matching input with `just test DAY FILE`.
ANSWERS := [MAX_DAY + 1]struct {
	part1, part2: Maybe(int),
}{
	0 = {part1 = 7022, part2 = 74},
	1 = {part1 = 43206436, part2 = 69086280},
}

SELECTED_DAY :: #config(AOC_TEST_DAY, -1)

example_answer :: proc(t: ^testing.T, part: int, text: string) -> Maybe(int) {
	if text == "" || text == "-" do return nil
	value, ok := strconv.parse_int(text, 10)
	if !testing.expectf(t, ok, "invalid example answer for part %d: %q", part, text) do return nil
	return value
}

@(test)
solution_answers :: proc(t: ^testing.T) {
	path := os.get_env("AOC_TEST_INPUT", context.temp_allocator)
	if SELECTED_DAY == -1 && path == "" do return
	day := SELECTED_DAY
	if !testing.expectf(t, 0 <= day && day <= MAX_DAY, "invalid day %d; expected 0..%d", day, MAX_DAY) {
		return
	}
	if !testing.expect(t, path != "", "supply an input path after the day number") do return
	answers := ANSWERS[day]
	mode := os.get_env("AOC_TEST_MODE", context.temp_allocator)
	switch mode {
	case "example":
		answers.part1 = example_answer(t, 1, os.get_env("AOC_EXAMPLE_PART1", context.temp_allocator))
		answers.part2 = example_answer(t, 2, os.get_env("AOC_EXAMPLE_PART2", context.temp_allocator))
		if !testing.expect(t, answers.part1 != nil || answers.part2 != nil, "supply at least one expected example answer") do return
	case "finish":
		if !testing.expectf(t, answers.part1 != nil && answers.part2 != nil, "record both accepted answers for day %02d in solutions_test.odin", day) do return
	case:
		if !testing.expectf(t, answers.part1 != nil || answers.part2 != nil, "day %02d has no recorded answers", day) do return
	}
	solver := SOLVERS[day]
	if !testing.expectf(t, solver != nil, "day %02d has answers but no solver", day) do return

	input, ok := aoc.open_input(strings.clone_to_cstring(path, context.temp_allocator))
	if !testing.expectf(t, ok, "could not open %s", path) do return
	defer aoc.close_input(input)

	part1, part2: int
	{
		// Match the CLI so examples catch accidental default allocations.
		context.allocator = mem.panic_allocator()
		part1, part2 = solver(input)
	}
	if expected, check := answers.part1.?; check {
		testing.expectf(t, part1 == expected, "day %02d part 1: got %d, expected %d", day, part1, expected)
	}
	if expected, check := answers.part2.?; check {
		testing.expectf(t, part2 == expected, "day %02d part 2: got %d, expected %d", day, part2, expected)
	}
}

@(test)
day_00_example :: proc(t: ^testing.T) {
	cases := [?]struct {input: string, answers: [2]int}{
		{"##.\r\n###\n..#", {6, 3}}, // A row wins.
		{"#\r\n#.#\n#\n\n#", {5, 4}}, // A column wins on a ragged map.
		{"", {0, 0}},
	}
	for c in cases {
		part1, part2 := SOLVERS[0](transmute([]u8)c.input)
		testing.expect_value(t, [2]int{part1, part2}, c.answers)
	}
}
