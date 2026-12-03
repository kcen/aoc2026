package aoc

import "base:intrinsics"

@(private)
is_digit :: proc(c: u8) -> bool {
    return c >= '0' && c <= '9'
}

@(private)
seek_number :: proc(s: ^Scanner, $allow_sign: bool) -> bool {
    for s.pos < s.len {
        c := s.ptr[s.pos]
        if is_digit(c) do return true
        when allow_sign {
            if (c == '-' || c == '+') && s.pos + 1 < s.len && is_digit(s.ptr[s.pos + 1]) {
                return true
            }
        }
        s.pos += 1
    }
    return false
}

// next_uint skips to the next digit and reads a nonnegative decimal value into
// T. It returns (0, false) when no number remains and does not check overflow.
next_uint :: proc(s: ^Scanner, $T: typeid) -> (value: T, ok: bool) #optional_ok {
    return scan_integer(s, T, false)
}

// next_int skips to the next decimal integer, accepting a leading '-' or '+'.
// It returns 0 at EOF and does not check for overflow.
next_int :: proc(s: ^Scanner, $T: typeid) -> T {
    value, _ := scan_integer(s, T, true)
    return value
}

@(private)
scan_integer :: proc(s: ^Scanner, $T: typeid, $allow_sign: bool) -> (T, bool) {
    #assert(intrinsics.type_is_integer(T))
    when allow_sign {
        #assert(
            !intrinsics.type_is_unsigned(T),
            "next_int requires a signed integer type; use next_uint instead",
        )
    }
    if !seek_number(s, allow_sign) do return 0, false

    i := s.pos
    when allow_sign {
        sign := s.ptr[i]
        if sign == '-' || sign == '+' do i += 1
    }
    value: T
    for ; i < s.len; i += 1 {
        digit := s.ptr[i] - '0'
        if digit > 9 do break
        value = value * 10 + T(digit)
    }
    s.pos = i
    when allow_sign {
        if sign == '-' do value = -value
    }
    return value, true
}

// next_ints parses `N` consecutive integers into a fixed-size array.
// Unsigned element types use next_uint; signed types use next_int.
next_ints :: proc(s: ^Scanner, $N: int, $T: typeid) -> [N]T {
    res: [N]T
    for i in 0 ..< N {
        res[i], _ = scan_integer(s, T, !intrinsics.type_is_unsigned(T))
    }
    return res
}

// next_line_ints consumes one line starting at the cursor, including its line
// terminator if present. It writes at most len(out) integers and discards any
// extras on that line. A blank line returns (0, true); EOF returns (0, false).
next_line_ints :: proc(s: ^Scanner, out: []$T) -> (count: int, ok: bool) {
    if is_eof(s) do return 0, false
    sub := scanner_init(next_line(s))
    for count < len(out) {
        value, found := scan_integer(&sub, T, !intrinsics.type_is_unsigned(T))
        if !found do break
        out[count] = value
        count += 1
    }
    return count, true
}
