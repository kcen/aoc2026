package aoc

import "core:container/small_array"
import "core:mem"
import "core:slice"
import "core:testing"

@(test)
parsed_rows :: proc(t: ^testing.T) {
    context.allocator = scoped_temp().allocator
    input := transmute([]u8)string("1,2\r\n\r\n-3,0,4\n5")
    text := lines(input)
    testing.expect(t, slice.equal(text, []string{"1,2", "", "-3,0,4", "5"}))
    testing.expect(t, slice.equal(lines(transmute([]u8)string("a\n\n")), []string{"a", ""}))
    testing.expect(t, slice.equal(ints(input), []int{1, 2, -3, 0, 4, 5}))
    rows := int_rows(input)
    if testing.expect_value(t, len(rows), 4) {
        testing.expect(t, slice.equal(rows[0], []int{1, 2}))
        testing.expect_value(t, len(rows[1]), 0)
        testing.expect(t, slice.equal(rows[2], []int{-3, 0, 4}))
        testing.expect(t, slice.equal(rows[3], []int{5}))
    }

    fields := field_rows(transmute([]u8)string("a,,b,\n\nc\n"), ",")
    if testing.expect_value(t, len(fields), 3) {
        testing.expect(t, slice.equal(fields[0], []string{"a", "", "b", ""}))
        testing.expect_value(t, len(fields[1]), 0)
        testing.expect(t, slice.equal(fields[2], []string{"c"}))
    }
    words := field_rows(transmute([]u8)string("red  7\n\tblue\t-2"))
    if testing.expect_value(t, len(words), 2) {
        testing.expect(t, slice.equal(words[0], []string{"red", "7"}))
        testing.expect(t, slice.equal(words[1], []string{"blue", "-2"}))
    }
    testing.expect_value(t, len(lines(nil)), 0)
    testing.expect_value(t, len(int_rows(nil)), 0)
    testing.expect_value(t, len(field_rows(nil)), 0)
}

@(test)
scanner_sections :: proc(t: ^testing.T) {
    s := scanner_init(transmute([]u8)string(".#\r\n#@\r\n\r\n7 -6 4\n1\n\nabc -> zzz"))
    g := grid_init(&s)
    testing.expect_value(t, g.stride, 4)
    if testing.expect(t, grid_in_bounds(g, 1, 1)) {
        testing.expect_value(t, grid_at(g, 1, 1), '@')
    }
    testing.expect(t, at_blank_line(&s))
    row: [3]i64
    n, ok := next_line_ints(&s, row[:])
    testing.expect(t, ok && n == 3 && row == [3]i64{7, -6, 4})
    n, ok = next_line_ints(&s, row[:])
    testing.expect(t, ok && n == 1 && row[0] == 1)
    testing.expect(t, at_blank_line(&s))
    first, first_ok := next_node_id3(&s)
    last, last_ok := next_node_id3(&s)
    testing.expect(t, first_ok && int(first) == 28)
    testing.expect(t, last_ok && int(last) == NODE_ID_COUNT - 1 && is_eof(&s))
}

@(test)
scanner_unsigned :: proc(t: ^testing.T) {
    s := scanner_init(transmute([]u8)string("0, 42,\n"))
    value, ok := next_uint(&s, int)
    testing.expect(t, ok && value == 0)
    testing.expect_value(t, next_uint(&s, int), 42)
    value, ok = next_uint(&s, int)
    testing.expect(t, !ok && value == 0 && is_eof(&s))
}

@(test)
byte_counts :: proc(t: ^testing.T) {
    // An all-match buffer exercises the vector, batch, and scalar tail joins.
    buf: [512]u8
    lengths := [?]int{0, 1, 15, 16, 17, 239, 240, 241, 255, 256, 511, 512}
    for n in lengths do testing.expect_value(t, count_byte(buf[:n], 0), n)
    buf[127] = 'x'
    s := scanner_init(buf[:])
    testing.expect_value(t, find_byte(&s, 'x'), 127)
    testing.expect_value(t, find_byte(&s, 'y'), len(buf))
}

@(test)
scanner_delimiters :: proc(t: ^testing.T) {
    s := scanner_init(transmute([]u8)string("|||abc|def|ghi"))
    delim := peek(&s)
    skip_char(&s, delim)
    testing.expect_value(t, string(next_field(&s, delim)), "abc")
    skip_until(&s, delim)
    testing.expect_value(t, next_byte(&s), delim)
    testing.expect_value(t, string(next_field(&s, delim)), "ghi")
    testing.expect(t, is_eof(&s))
}

@(test)
temp_scope_rewinds :: proc(t: ^testing.T) {
    outer := scoped_temp()
    kept := make([]u8, 8, outer.allocator)
    kept[0] = 42
    address: uintptr
    {
        context.allocator = scoped_temp().allocator
        scratch := make([]u8, 32)
        scratch[0] = 123
        address = uintptr(raw_data(scratch))
    }
    reused := make([]u8, 32, use_temp())
    testing.expect_value(t, uintptr(raw_data(reused)), address)
    testing.expect_value(t, reused[0], 0)
    testing.expect_value(t, kept[0], 42)
}

@(test)
scratch_arenas :: proc(t: ^testing.T) {
    buf: [128]u8
    stack: Strict_Stack_Arena
    allocator := use_strict_stack_arena(buf[:], &stack)
    data := make([]u8, 8, allocator)
    data[0] = 42
    testing.expect_value(t, buf[0], 42)
    testing.expect_value(t, mem.free(raw_data(data), allocator), .Mode_Not_Implemented)
    {
        context.temp_allocator = allocator
        testing.expect_value(t, reset_temp(), .None)
        testing.expect_value(t, stack.arena.offset, 0)
    }

    arena: Growing_Arena
    {
        context.allocator = use_growing_arena(&arena, 64 * mem.Kilobyte)
        first := arena.curr_block
        testing.expect_value(t, first.committed, 0)
        small := make([]u8, 4 * mem.Kilobyte)
        small[0] = 17
        large := make([]u8, 256 * mem.Kilobyte)
        large[len(large) - 1] = 29
        testing.expect(t, arena.curr_block != first)
        testing.expect_value(t, small[0], 17)
        testing.expect_value(t, large[len(large) - 1], 29)
    }
    testing.expect(t, arena.curr_block == nil && arena.total_reserved == 0)
}

@(test)
stack_containers :: proc(t: ^testing.T) {
    queue: Stack_Array(1, int)
    testing.expect(t, small_array.push_back(&queue, 42))
    testing.expect(t, !small_array.push_back(&queue, 43))
    testing.expect_value(t, small_array.get(queue, 0), 42)

    seen: Stack_Map(1, u8, int)
    stack_map_set(&seen, 'A', 1)
    stack_map_set(&seen, 'A', 2) // Updates work at capacity.
    value, ok := stack_map_get(&seen, 'A')
    testing.expect(t, ok && value == 2)
    stack_map_clear(&seen)
    testing.expect(t, !stack_map_has(&seen, 'A'))
}
