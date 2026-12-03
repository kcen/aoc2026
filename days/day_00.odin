package days

import "../aoc"

// Part 1 counts all trees ('#'). Part 2 finds the most trees in any row or column.
day_00 :: proc(input: []u8) -> (part1, part2: int) {
    context.allocator = aoc.scoped_temp().allocator
    columns := make([dynamic]int)
    sc := aoc.scanner_init(input)
    for !aoc.is_eof(&sc) {
        row := aoc.next_line(&sc)
        if len(row) > len(columns) {
            if err := resize(&columns, len(row)); err != nil {
                panic("Could not allocate column counts")
            }
        }
        trees: int
        for tile, x in row {
            if tile == '#' {
                trees += 1
                columns[x] += 1
            }
        }
        part1 += trees
        part2 = max(part2, trees)
    }
    for trees in columns do part2 = max(part2, trees)
    return
}
