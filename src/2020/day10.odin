package day10

import utils "../utils/odin/aoc"
import "core:strings"
import "core:slice"
import "core:strconv"

INPUT :: #load("../../inputs/2020/day10.txt", string)

main :: proc() {
    // https://adventofcode.com/2020/day/10
    utils.print_title(2020, 10, "Adapter Array")

    m := utils.monitor_start()
    defer utils.monitor_end(m)

    adapters := parse_adapters(INPUT, context.temp_allocator)

    part1 := part1(adapters[:])
    utils.print_ans(.Part1, part1)
    assert(2_059 == part1)

    part2 := part2(adapters[:])
    utils.print_ans(.Part2, part2)
    assert(86_812_553_324_672 == part2)
}

parse_adapters :: proc(input: string, allocator := context.allocator) -> [dynamic]int {
    adapters := make([dynamic]int, allocator)

    for line in strings.split_lines(input, context.temp_allocator) {
        n := strconv.parse_int(line) or_continue
        append(&adapters, n)
    }

    return adapters
}

part1 :: proc(adapters: []int) -> int {
    adapters := slice.clone_to_dynamic(adapters, context.temp_allocator)
    slice.sort(adapters[:])
    append(&adapters, slice.last(adapters[:]) + 3)

    diffs: [4]int
    prev := 0
    for a in adapters {
        diffs[a - prev] += 1
        prev = a
    }

    return diffs[1] * diffs[3]
}

part2 :: proc(adapters: []int) -> int {
    adapters := slice.clone_to_dynamic(adapters, context.temp_allocator)
    slice.sort(adapters[:])
    append(&adapters, slice.last(adapters[:]) + 3)
    inject_at(&adapters, 0, 0)

    dp := make([dynamic]int, context.temp_allocator)
    append(&dp, 1)

    for i in 1..<len(adapters) {
        append(&dp, 0)
        for j := i - 1; j >= 0; j -= 1 {
            assert(adapters[i] > adapters[j])
            if adapters[i] - adapters[j] > 3 do break
            dp[i] += dp[j]
        }
    }

    return slice.last(dp[:])
}

import "core:testing"

@(test)
example :: proc(t: ^testing.T) {
    example1 := [?]int{16,10,15,5,1,11,7,19,6,12,4}
    example2 := [?]int{28,33,18,42,31,14,46,20,48,47,24,23,49,45,19,38,39,11,1,32,25,35,8,17,7,9,4,2,34,10,3}
    testing.expect_value(t, part1(example1[:]), 35)
    testing.expect_value(t, part1(example2[:]), 220)
    testing.expect_value(t, part2(example1[:]), 8)
    testing.expect_value(t, part2(example2[:]), 19208)
}
