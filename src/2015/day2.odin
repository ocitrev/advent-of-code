package day2

import utils "../utils/odin/aoc"
import "core:fmt"
import "core:strings"
import "core:strconv"

INPUT :: #load("../../inputs/2015/day2.txt", string)

main :: proc() {
    // https://adventofcode.com/2015/day/2
    utils.print_title(2015, 2, "I Was Told There Would Be No Math")

    m := utils.monitor_start()
    defer utils.monitor_end(m)

    input := strings.trim_right(INPUT, "\n")

    part1 := part1(input)
    utils.print_ans(.Part1, part1)
    assert(1586300 == part1)

    part2 := part2(input)
    utils.print_ans(.Part2, part2)
    assert(3737498 == part2)
}

Box :: struct {
    width: int,
    height: int,
    depth: int,
}

parse_box :: proc(input: string) -> Box {
    parts := strings.split(input, "x", context.temp_allocator)
    w := strconv.parse_int(parts[0]) or_else 0
    h := strconv.parse_int(parts[1]) or_else 0
    d := strconv.parse_int(parts[2]) or_else 0
    return Box{w, h, d}
}

box_area :: proc(box: Box) -> int {
    area_fb := box.width * box.height;
    area_tb := box.width * box.depth;
    area_lr := box.height * box.depth;
    return 2 * area_fb + 2 * area_tb + 2 * area_lr + min(area_fb, area_tb, area_lr);
}

box_length :: proc(box: Box) -> int {
    perim_fb := (box.width + box.height) * 2;
    perim_tb := (box.width + box.depth) * 2;
    perim_lr := (box.height + box.depth) * 2;
    return min(perim_fb, perim_tb, perim_lr) + box.width * box.height * box.depth;
}

part1 :: proc(input: string) -> int {
    context.allocator = context.temp_allocator
    total := 0
    for line in strings.split_lines(input) {
        b := parse_box(line)
        total += box_area(b)
    }

    return total
}

part2 :: proc(input: string) -> int {
    context.allocator = context.temp_allocator
    total := 0
    for line in strings.split_lines(input) {
        b := parse_box(line)
        total += box_length(b)
    }

    return total
}

import "core:testing"

@(test)
example :: proc(t: ^testing.T) {
    testing.expect_value(t, parse_box("1x2x3"), Box{1,2,3})

    b1 := parse_box("2x3x4")
    b2 := parse_box("1x1x10")
    testing.expect_value(t, box_area(b1), 58)
    testing.expect_value(t, box_area(b2), 43)

    ex := """
    2x3x4
    1x1x10
    """
    testing.expect_value(t, part1(ex), 101)
    testing.expect_value(t, part2(ex), 48)
}
