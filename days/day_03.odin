package days

import "../aoc"

day_03 :: proc(input: []u8) -> (part1, part2: int) {
    context.allocator = aoc.scoped_temp().allocator
    sc := aoc.scanner_init(input)
    grid := aoc.grid_init(&sc)
    is_tree := proc(grid: aoc.Grid, x, y: int) -> bool {
        return aoc.grid_at(grid, x, y) == u8('#')
    }

    Tree :: struct {
        x, y: int,
    }
    trees := make([dynamic]Tree)
    for y in 0 ..< grid.height {
        for x in 0 ..< grid.width {
            if !is_tree(grid, x, y) do continue
            append(&trees, Tree{x, y})
        }
    }

    for first, i in trees {
        for second in trees[i + 1:] {
            length_x, length_y := second.x - first.x, second.y - first.y

            // filter to only down right
            if length_x <= 0 || length_y <= 0 do continue

            if length_x == length_y &&
               is_tree(grid, second.x, first.y) &&
               is_tree(grid, first.x, second.y) {
                part1 += 1
                part2 += 1
            }

            if length_y <= first.x &&
               second.y + length_x < grid.height &&
               is_tree(grid, first.x - length_y, first.y + length_x) &&
               is_tree(grid, second.x - length_y, second.y + length_x) {
                part2 += 1
            }
        }
    }
    return
}
