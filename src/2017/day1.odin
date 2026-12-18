package day1

import utils "../utils/odin/aoc"
import "core:strings"

INPUT :: #load("../../inputs/2017/day1.txt", string)

main :: proc() {
    // https://adventofcode.com/2017/day/1
    utils.print_title(2017, 1, "Inverse Captcha")

    m := utils.monitor_start()
    defer utils.monitor_end(m)

    input := strings.trim_right(INPUT, "\n")

    part1 := part1(input)
    utils.print_ans(.Part1, part1)
    assert(1150 == part1)

    part2 := part2(input)
    utils.print_ans(.Part2, part2)
    assert(1064 == part2)
}

part1 :: proc(input: string) -> int {
    sum := 0
    l := len(input)

    for c,i in input {
        next := input[(i + 1) % l]
        if (u8(c) == next) {
            sum += int(c - '0')
        }
    }

    return sum
}

part2 :: proc(input: string) -> int {
    sum := 0
    l := len(input)
    half := l / 2

    for c,i in input {
        next := input[(i + half) % l]
        if (u8(c) == next) {
            sum += int(c - '0')
        }
    }

    return sum
}

import "core:testing"

@(test)
example :: proc(t: ^testing.T) {
    testing.expect_value(t, part1("1122"), 3)
    testing.expect_value(t, part1("1111"), 4)
    testing.expect_value(t, part1("1234"), 0)
    testing.expect_value(t, part1("91212129"), 9)

    testing.expect_value(t, part2("1212"), 6)
    testing.expect_value(t, part2("1221"), 0)
    testing.expect_value(t, part2("123425"), 4)
    testing.expect_value(t, part2("123123"), 12)
    testing.expect_value(t, part2("12131415"), 4)
}
