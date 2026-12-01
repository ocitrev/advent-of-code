package day1

import utils "../odin-utils"
import "core:fmt"
import "core:slice"
import "core:sort"

INPUT :: #load("../../inputs/2026/day1.txt", string)

main :: proc() {
    // https://adventofcode.com/2026/day/1
    fmt.println("Day 1, 2026: Dusty Shed")

    input := utils.split_integers(INPUT, "\n")

    example := []int{57,57,55,57,76,78,57,45,43,78,43,76,43,78,57,45,57,76,43,43,76}
    assert(186_276 == part1(example))
    assert(193_050 == part2(example))

    part1 := part1(input[:])
    fmt.printfln("  Part 1: %v", part1)
    assert(100_387_260 == part1);

    part2 := part2(input[:])
    fmt.printfln("  Part 2: %v", part2)
    assert(259_561_484 == part2);
}

pair :: struct {
    value: int,
    count: int,
}

part1 :: proc(input: []int) -> int {

    counts := make(map[int]int)

    for n in input {
        counts[n] += 1
    }

    calculated := make([dynamic]pair)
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

    for n in input {
        counts[n] += 1
    }

    calculated := make([dynamic]pair)
    for k,v in counts {
        append(&calculated, pair{k,v})
    }

    slice.sort_by(calculated[:], proc(a, b: pair) -> bool {
        return a.count < b.count
    })

    return calculated[0].value * calculated[1].value * calculated[2].value
}
