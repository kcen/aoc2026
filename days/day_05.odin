package days

import "../aoc"
import "core:strconv"
import "core:strings"

@(private = "file")
ButtonTypes :: enum {
    Add,
    Mult,
    Div,
    Swap,
    Oct,
    Bksp,
}

@(private = "file")
Button :: struct {
    operation:        ButtonTypes,
    value, magnitude: int,
    from, to:         string,
}

day_05 :: proc(input: []u8) -> (part1, part2: int) {
    context.allocator = aoc.scoped_temp().allocator
    sc := aoc.scanner_init(input)
    buttons := make([dynamic]Button)
    for {
        token := aoc.next_token(&sc)
        if len(token) == 0 do break
        append(&buttons, parse_button(string(token)))
    }

    seen := make(map[int]bool)
    visit_displays(buttons[:], 0, 3, &seen)
    for value in seen {
        part1 += value
    }

    part2 = visit_all_displays(buttons[:])
    return
}

@(private = "file")
parse_button :: proc(token: string) -> Button {
    label := token[1:len(token) - 1]

    switch label[0] {
    case 'o':
        return {operation = .Oct}
    case 'b':
        return {operation = .Bksp}
    case '*':
        return {operation = .Mult, value = button_number(label[1:])}
    case '/':
        divisor := button_number(label[1:])
        return {operation = .Div, value = divisor}
    }

    if len(label) == 4 do return {operation = .Swap, from = label[:1], to = label[3:]}

    magnitude := 1
    for _ in 0 ..< len(label) do magnitude *= 10
    return {operation = .Add, value = button_number(label), magnitude = magnitude}
}

@(private = "file")
button_number :: proc(text: string) -> int {
    value, ok := strconv.parse_int(text)
    return value
}

@(private = "file")
press_button :: proc(button: Button, display: int) -> int {
    switch button.operation {
    case .Add:
        return display * button.magnitude + button.value
    case .Mult:
        return display * button.value
    case .Div:
        return display / button.value
    case .Bksp:
        return display / 10
    case .Oct:
        buf: [32]u8
        return button_number(strconv.write_int(buf[:], i64(display), 8))
    case .Swap:
        buf: [32]u8
        digits := strconv.write_int(buf[:], i64(display), 10)
        replaced, _ := strings.replace_all(digits, button.from, button.to)
        return button_number(replaced)
    }
    unreachable()
}

@(private = "file")
visit_displays :: proc(buttons: []Button, display, presses_left: int, seen: ^map[int]bool) {
    // A repeated display can be reached with a different number of presses left.
    seen^[display] = true
    if presses_left == 0 do return
    for button in buttons {
        visit_displays(buttons, press_button(button, display), presses_left - 1, seen)
    }
}

@(private = "file")
visit_all_displays :: proc(buttons: []Button) -> (total: int) {
    seen: [10000]bool
    seen[0] = true
    pending := make([dynamic]int)
    append(&pending, 0)

    for len(pending) > 0 {
        display := pop(&pending)
        for button in buttons {
            next := press_button(button, display)
            // Over-limit presses leave the display unchanged, so they add no new state.
            if uint(next) >= len(seen) || seen[next] do continue
            seen[next] = true
            total += next
            append(&pending, next)
        }
    }
    return
}
