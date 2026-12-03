package days

day_02 :: proc(input: []u8) -> (part1, part2: int) {

    Colors :: enum u8 {
        R = u8('r'),
        O = u8('o'),
        Y = u8('y'),
        G = u8('g'),
        B = u8('b'),
        V = u8('v'),
    }
    waypoint_count :: len(Colors)

    Color_Order := [256]int {
        Colors.R = 0,
        Colors.O = 1,
        Colors.Y = 2,
        Colors.G = 3,
        Colors.B = 4,
        Colors.V = 5,
    }

    previous_pos, loops, program_len := 0, 0, 0
    seen_colors: bit_set[Colors]

    for program_step in input {
        if program_step == '\n' do break
        program_len += 1
        pos := Color_Order[program_step]

        // revisiting the same color takes a full cycle
        loops += int(pos <= previous_pos)
        previous_pos = pos

        seen_colors += {Colors(program_step)}
    }

    part1 = waypoint_count * loops + previous_pos
    part2 = waypoint_count * program_len - card(seen_colors)

    return
}
