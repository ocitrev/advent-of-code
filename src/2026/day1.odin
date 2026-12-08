package day1

import utils "../utils/odin/aoc"
import "core:slice"

INPUT :: #load("../../inputs/2026/day1.txt", string)

main :: proc() {
    // https://adventofcode.com/2026/day/1
    utils.print_title(2026, 1, "Dusty Shed")

    m := utils.monitor_start()
    defer utils.monitor_end(m)

    input := utils.split_integers(INPUT, "\n")
    defer delete(input)

    part1 := part1(input[:])
    utils.print_ans(.Part1, part1)
    assert(100_387_260 == part1)

    part2 := part2(input[:])
    utils.print_ans(.Part2, part2)
    assert(259_561_484 == part2)
}

pair :: struct {
    value: int,
    count: int,
}

part1 :: proc(input: []int) -> int {

    counts := make(map[int]int)
    defer delete(counts)

    for n in input {
        counts[n] += 1
    }

    calculated := make([dynamic]pair)
    defer delete(calculated)

    for k,v in counts {
        append(&calculated, pair{k,v})
    }

    slice.sort_by(calculated[:], proc(a, b: pair) -> bool {
        return a.count > b.count
    })

    return calculated[0].value * calculated[1].value * calculated[2].value
}

part2 :: proc(input: []int) -> int {
    counts := make(map[int]int)
    defer delete(counts)

    for n in input {
        counts[n] += 1
    }

    calculated := make([dynamic]pair)
    defer delete(calculated)

    for k,v in counts {
        append(&calculated, pair{k,v})
    }

    slice.sort_by(calculated[:], proc(a, b: pair) -> bool {
        return a.count < b.count
    })

    return calculated[0].value * calculated[1].value * calculated[2].value
}

import "core:testing"

@(test)
example :: proc(t: ^testing.T) {
    example := []int{57,57,55,57,76,78,57,45,43,78,43,76,43,78,57,45,57,76,43,43,76}
    testing.expect_value(t, part1(example), 186_276)
    testing.expect_value(t, part2(example), 193_050)
}
