package aoc

import "base:intrinsics"
import "core:bytes"
import "core:simd"

// find_byte returns the absolute index of the next target at or after s.pos,
// or s.len if it is not present. The cursor does not move.
find_byte :: proc(s: ^Scanner, target: u8) -> int {
    index := bytes.index_byte(rest(s), target)
    return index < 0 ? s.len : s.pos + index
}

// count_byte returns the number of occurrences of target in buf.
count_byte :: proc(buf: []u8, target: u8) -> (total: int) {
    LANES :: size_of(simd.u8x16)
    // Even an all-match batch must fit in a byte before the horizontal sum.
    BATCH_BYTES :: (255 / LANES) * LANES
    needle: simd.u8x16 = target
    // Keep the tail's 0..15 bound visible to the optimizer.
    tail_len := len(buf) & (LANES - 1)
    vector_end := len(buf) - tail_len
    i := 0
    for i < vector_end {
        end := i + min(vector_end - i, BATCH_BYTES)
        counts: simd.u8x16
        for ; i < end; i += LANES {
            block := intrinsics.unaligned_load((^simd.u8x16)(&buf[i]))
            counts -= simd.lanes_eq(block, needle) // Subtracting 0xff adds one.
        }
        total += int(simd.reduce_add_ordered(counts))
    }

    for offset in 0 ..< tail_len do total += int(buf[vector_end + offset] == target)
    return
}

// fourcc packs four compile-time bytes into a little-endian u32 for keyword dispatch.
fourcc :: proc($S: string) -> u32 {
    #assert(len(S) == 4, "fourcc requires exactly four bytes")
    return u32(S[0]) | (u32(S[1]) << 8) | (u32(S[2]) << 16) | (u32(S[3]) << 24)
}

// peek_fourcc reads four bytes as little-endian without advancing.
// It returns zero when fewer than four bytes remain.
peek_fourcc :: proc(s: ^Scanner) -> u32 {
    if remaining(s) < 4 do return 0
    return u32(intrinsics.unaligned_load((^u32le)(&s.ptr[s.pos])))
}
