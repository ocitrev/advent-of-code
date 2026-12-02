package day2

import utils "../odin-utils"
import "core:fmt"
import "core:slice"
import "core:unicode/utf8"
import "core:strings"

INPUT :: #load("../../inputs/2026/day2.txt", string)

main :: proc() {
    // https://adventofcode.com/2026/day/2
    fmt.println("Day 2, 2026: Fulminating Farmland")

    part1 := part1(INPUT[:])
    fmt.printfln("  Part 1: %v", part1)
    assert(3397 == part1)

    part2 := part2(INPUT[:])
    fmt.printfln("  Part 2: %v", part2)
    assert(5515 == part2)
}

part1 :: proc(program: string) -> int {
    order := "roygbv"
    dist := 0

    for next in program {
        offset := dist % len(order)
        c := rune(order[offset])

        if next == c {
            dist += len(order)
            continue
        }

        for c, i in order {
            if next == c {
                delta: int
                if i > offset {
                    delta = i - offset
                } else {
                    delta = i + len(order) - offset
                }

                dist += delta
            }
        }
    }

    return dist
}

get_sort_value :: proc(r: rune) -> int {
    switch r {
        case 'r': return 0
        case 'v': return 1
        case 'b': return 2
        case 'g': return 3
        case 'y': return 4
        case 'o': return 5
        case: panic("Invalid input")
    }
}

part2 :: proc(program: string) -> int {
    runes := utf8.string_to_runes(strings.trim_right(program, "\r\n"))
    defer delete(runes)

    slice.sort_by(runes, proc(a, b: rune) -> bool {
        return get_sort_value(a) < get_sort_value(b)
    })

    sorted := utf8.runes_to_string(runes[:])
    defer delete(sorted)
    return part1(sorted[:])
}

import "core:testing"

@(test)
example :: proc(t: ^testing.T) {
    testing.expect_value(t, part1("obbvb"), 16)
    testing.expect_value(t, part1("roygbv"), 11)
    testing.expect_value(t, part1("vbgyor"), 30)
    testing.expect_value(t, part1("vvvvvv"), 35)

    testing.expect_value(t, part2("rybryb"), 32)
    testing.expect_value(t, part2("vrvbvg"), 33)
    testing.expect_value(t, part2("groovyyoyo"), 55)
    testing.expect_value(t, part2("roygbvroygbvroygbv"), 103)
}
