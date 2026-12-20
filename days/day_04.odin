package days

import "../aoc"

@(private = "file")
shortest_pattern :: proc(pattern: []u8) -> int {
    periods: for period in 1 ..< len(pattern) {
        for slot in 0 ..< period {
            known: u8
            for i := slot; i < len(pattern); i += period {
                color := pattern[i]
                if color == '?' do continue
                if known != 0 && color != known do continue periods
                known = color
            }
        }
        return period
    }
    return len(pattern)
}

day_04 :: proc(input: []u8) -> (part1, part2: int) {
    context.allocator = aoc.scoped_temp().allocator
    sc := aoc.scanner_init(input)

    all_barcodes: [dynamic]u8

    for !aoc.is_eof(&sc) {
        line := aoc.next_line(&sc)
        append(&all_barcodes, ..line)
        part1 += shortest_pattern(line)
    }

    part2 = shortest_pattern(all_barcodes[:])
    return
}
