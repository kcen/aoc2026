package days

import "../aoc"

@(private = "file")
shift_right_from :: proc(s: []Qty, from: int) {
    for j := len(s) - 1; j > from; j -= 1 {
        s[j] = s[j - 1]
    }
}

@(private = "file")
Qty :: struct {
    id, count: int,
}

day_01 :: proc(input: []u8) -> (part1, part2: int) {
    counts: [1000]int // ids are 3 digit numbers
    s := aoc.scanner_init(input)
    for id in aoc.next_uint(&s, int) {
        counts[id] += 1
    }

    top_N :: 3
    most, least: [top_N]Qty
    for count, id in counts {
        if count == 0 do continue

        for slot, i in most {
            if count > slot.count {
                shift_right_from(most[:], i)
                most[i] = Qty{id, count}
                break
            }
        }

        for slot, i in least {
            if slot.count == 0 || count < slot.count {
                shift_right_from(least[:], i)
                least[i] = Qty{id, count}
                break
            }
        }
    }

    part1, part2 = 1, 1
    for i in (0 ..< top_N) {
        part1 *= most[i].id
        part2 *= least[i].id
    }
    return
}
