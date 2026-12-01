package days

import "../aoc"
import "core:slice"


day_01 :: proc(input: []u8) -> (part1, part2: int) {
	context.allocator = aoc.scoped_temp().allocator
	ids := aoc.ints(input)
	counts := make(map[int]int)
	for id in ids {
		counts[id] += 1
	}

	ranked, err := slice.map_entries(counts)
	slice.sort_by_key(ranked, proc(e: slice.Map_Entry(int, int)) -> int {
		return e.value
	})

	part1 = 1
	part2 = 1

	for entry in ranked[:3] {
		part1 *= entry.key
	}

	for entry in ranked[len(ranked) - 3:] {
		part2 *= entry.key
	}

	return
}
