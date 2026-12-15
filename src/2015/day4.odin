package day4

import utils "../utils/odin/aoc"
import "core:crypto/legacy/md5"
import "core:slice"
import "core:strings"

INPUT :: #load("../../inputs/2015/day4.txt", string)

main :: proc() {
    // https://adventofcode.com/2015/day/4
    utils.print_title(2015, 4, "The Ideal Stocking Stuffer")

    m := utils.monitor_start()
    defer utils.monitor_end(m)

    input := strings.trim_right(INPUT, "\n")

    part1 := part1(input)
    utils.print_ans(.Part1, part1)
    assert(117_946 == part1)

    part2 := part2(input)
    utils.print_ans(.Part2, part2)
    assert(3_938_038 == part2)
}

init_hash :: proc(key: string) -> md5.Context {
    ctx: md5.Context
    md5.init(&ctx)
    md5.update(&ctx, transmute([]u8)key)
    return ctx
}

mine :: proc(key: string, n: int) -> [16]u8 {
    ctx := init_hash(key)
    return mine_from_context(ctx, n)
}

mine_from_context :: proc(ctx: md5.Context, n: int) -> [16]u8 {
    ctx := ctx
    buffer: [16]u8
    len := 0
    value := n

    for value > 0 {
        buffer[len] = u8(value % 10) + '0'
        value /= 10
        len += 1
    }

    slice.reverse(buffer[:len])
    md5.update(&ctx, buffer[:len])
    digest: [16]u8
    md5.final(&ctx, digest[:])
    return digest
}

part1 :: proc(key: string) -> int {
    ctx := init_hash(key)

    n := 0
    for {
        h := mine_from_context(ctx, n)
        if h[0] == 0 && h[1] == 0 && h[2] >> 4 == 0 {
            break
        }

        n += 1
    }

    return n
}

part2 :: proc(key: string) -> int {
    ctx := init_hash(key)

    n := 0
    for {
        h := mine_from_context(ctx, n)
        if h[0] == 0 && h[1] == 0 && h[2] == 0 {
            break
        }

        n += 1
    }

    return n
}

import "core:testing"

@(test)
mine_tests :: proc(t: ^testing.T) {
    hash_0 := [?]u8{9, 143, 107, 205, 70, 33, 211, 115, 202, 222, 78, 131, 38, 39, 180, 246}
    testing.expect_value(t, mine("test", 0), hash_0)

    hash_1 := [?]u8{90, 16, 94, 139, 157, 64, 225, 50, 151, 128, 214, 46, 162, 38, 93, 138}
    testing.expect_value(t, mine("test", 1), hash_1)
}
