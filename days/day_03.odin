package days

import "../aoc"

day_03 :: proc(input: []u8) -> (part1, part2: int) {

	context.allocator = aoc.scoped_temp().allocator
	sc := aoc.scanner_init(input)
	grid := aoc.grid_init(&sc)
	is_tree := proc(grid: aoc.Grid, x, y: int) -> bool {
		return aoc.grid_at(grid, x, y) == u8('#')
	}

	for y in 0 ..< grid.height {
		for x in 0 ..< grid.width {
			if !is_tree(grid, x, y) do continue

			for length in 1 ..< min(grid.width - x, grid.height - y) {
				if is_tree(grid, x + length, y) &&
				   is_tree(grid, x, y + length) &&
				   is_tree(grid, x + length, y + length) {
					part1 += 1
					part2 += 1
				}
			}

			for length_x in 1 ..< (grid.width - x) {
				for length_y in 1 ..< (grid.height - y) {
					a := x + length_x - length_y
					b := y + length_y + length_x
					c := x - length_y
					d := y + length_x

					if a < 0 || a >= grid.width || b < 0 || b >= grid.height || c < 0 || c >= grid.width || d < 0 || d >= grid.height {
						continue
					}

					if is_tree(grid, x + length_x, y + length_y) &&
					   is_tree(grid, a, b) &&
					   is_tree(grid, c, d) {
						part2 += 1
					}
				}
			}

		}
	}

	aoc.inspect(grid)
	return
}
