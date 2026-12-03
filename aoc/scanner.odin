// Package aoc contains zero-allocation helpers for Advent of Code solvers:
// memory-mapped input, a byte scanner, and 2D grid views.
//
// Use grid_init or next_line_ints at the start of a row, and at_blank_line
// between sections. To keep token readers such as next_node_id3 on one line,
// pass next_line's result to scanner_init and read tokens from that scanner.
//
// Nothing here allocates, copies the input, or depends on a day's format.
package aoc

// Scanner is a non-owning cursor over a byte buffer. It never allocates or
// copies. The `next_*` procedures consume input; the `peek_*` procedures do not.
Scanner :: struct {
    ptr: [^]u8,
    len: int,
    pos: int,
}

// scanner_init wraps `data` in a Scanner. The slice is not copied.
scanner_init :: proc(data: []u8) -> Scanner {
    return {ptr = raw_data(data), len = len(data)}
}

// is_eof reports whether the cursor is at or past the end of the buffer.
is_eof :: proc(s: ^Scanner) -> bool {
    return s.pos >= s.len
}

// remaining returns how many bytes are left to read.
remaining :: proc(s: ^Scanner) -> int {
    return max(s.len - s.pos, 0)
}

// rest returns everything from the cursor to EOF without copying.
rest :: proc(s: ^Scanner) -> []u8 {
    if s.pos >= s.len do return {}
    return s.ptr[s.pos:s.len]
}

// peek returns the next byte without advancing, or 0 at EOF.
peek :: proc(s: ^Scanner) -> u8 {
    if s.pos >= s.len do return 0
    return s.ptr[s.pos]
}

// peek_at returns the byte `offset` bytes ahead without advancing, or 0 if it is
// out of range.
peek_at :: proc(s: ^Scanner, offset: int) -> u8 {
    i := s.pos + offset
    if i < 0 || i >= s.len do return 0
    return s.ptr[i]
}

// next_byte consumes and returns one byte, or 0 at EOF.
next_byte :: proc(s: ^Scanner) -> u8 {
    if s.pos >= s.len do return 0
    b := s.ptr[s.pos]
    s.pos += 1
    return b
}

// skip advances by `n` bytes, clamped to the buffer.
skip :: proc(s: ^Scanner, n: int) {
    s.pos += clamp(n, -s.pos, s.len - s.pos)
}

// skip_char consumes consecutive occurrences of target.
skip_char :: proc(s: ^Scanner, target: u8) {
    for s.pos < s.len && s.ptr[s.pos] == target {
        s.pos += 1
    }
}

// skip_until advances to the next occurrence of target without consuming it.
// If target is absent, it advances to EOF.
skip_until :: proc(s: ^Scanner, target: u8) {
    s.pos = find_byte(s, target)
}

// skip_ws consumes ASCII whitespace (`<= ' '`).
skip_ws :: proc(s: ^Scanner) {
    for s.pos < s.len && s.ptr[s.pos] <= ' ' {
        s.pos += 1
    }
}

// skip_line advances past the next '\n' (or to EOF).
skip_line :: proc(s: ^Scanner) {
    consume_field(s, '\n')
}

// at_blank_line consumes one LF or CRLF at the cursor and returns true.
// Call at the start of a line to consume a section separator. On false the
// cursor does not move. Lines containing spaces or tabs are not blank.
at_blank_line :: proc(s: ^Scanner) -> bool {
    if is_eof(s) do return false
    if s.ptr[s.pos] == '\n' {
        s.pos += 1
        return true
    }
    if s.ptr[s.pos] == '\r' && remaining(s) >= 2 && s.ptr[s.pos + 1] == '\n' {
        s.pos += 2
        return true
    }
    return false
}

// next_line returns the bytes from the cursor to the next newline, consumes the
// newline, and strips a trailing '\r' (so CRLF inputs look like LF inputs).
// A cursor already on a newline yields an empty line. The slice aliases the input.
next_line :: proc(s: ^Scanner) -> []u8 {
    start := s.pos
    end := consume_field(s, '\n')
    if end > start && s.ptr[end - 1] == '\r' {
        end -= 1
    }
    return s.ptr[start:end]
}

// next_token skips leading whitespace and returns the next whitespace-delimited
// token, or an empty slice at EOF. The slice aliases the input.
next_token :: proc(s: ^Scanner) -> []u8 {
    skip_ws(s)
    start := s.pos
    for s.pos < s.len && s.ptr[s.pos] > ' ' {
        s.pos += 1
    }
    return s.ptr[start:s.pos]
}

// next_field returns the bytes up to delim, consuming delim if present. Useful for
// comma-, colon-, or pipe-separated input.
next_field :: proc(s: ^Scanner, delim: u8) -> []u8 {
    start := s.pos
    end := consume_field(s, delim)
    return s.ptr[start:end]
}

@(private)
consume_field :: proc(s: ^Scanner, delim: u8) -> int {
    end := find_byte(s, delim)
    s.pos = end < s.len ? end + 1 : s.len
    return end
}

// skip_blank_lines consumes consecutive empty lines and returns their count.
skip_blank_lines :: proc(s: ^Scanner) -> int {
    count := 0
    for at_blank_line(s) {
        count += 1
    }
    return count
}

// Node_ID is a packed three-letter lowercase ASCII identifier. It can be
// converted to int and used to index an array of NODE_ID_COUNT entries.
Node_ID :: distinct u16
NODE_ID_COUNT :: 26 * 26 * 26

// next_node_id3 skips separators and reads the next run of lowercase ASCII
// letters. A run of exactly three letters maps from aaa=0 through zzz=17575.
// A run of any other length is consumed and returns false, as does EOF.
next_node_id3 :: proc(s: ^Scanner) -> (Node_ID, bool) {
    for s.pos < s.len && !is_lower_ascii(s.ptr[s.pos]) {
        s.pos += 1
    }
    start := s.pos
    for s.pos < s.len && is_lower_ascii(s.ptr[s.pos]) {
        s.pos += 1
    }
    if s.pos - start != 3 do return 0, false

    a := u16(s.ptr[start] - 'a')
    b := u16(s.ptr[start + 1] - 'a')
    c := u16(s.ptr[start + 2] - 'a')
    return Node_ID((a * 26 + b) * 26 + c), true
}

@(private)
is_lower_ascii :: proc(c: u8) -> bool {
    return c >= 'a' && c <= 'z'
}
