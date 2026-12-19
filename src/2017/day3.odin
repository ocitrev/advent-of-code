package day3

import utils "../utils/odin/aoc"
import "core:strings"
import "core:strconv"
import "core:math"

INPUT :: #load("../../inputs/2017/day3.txt", string)

main :: proc() {
    // https://adventofcode.com/2017/day/3
    utils.print_title(2017, 3, "Spiral Memory")

    m := utils.monitor_start()
    defer utils.monitor_end(m)

    input, ok := strconv.parse_int(strings.trim_right_space(INPUT))
    assert(ok)

    part1 := part1(input)
    utils.print_ans(.Part1, part1)
    assert(430 == part1)

    part2 := part2(input)
    utils.print_ans(.Part2, part2)
    assert(312_453 == part2)
}

Direction :: utils.Direction
Coord :: utils.Coord

// https://stackoverflow.com/a/61231766
spiral :: proc(n: int) -> Coord {
    k := cast(int)math.ceil((math.sqrt(f64(n)) - 1) / 2)
    t := 2 * k + 1
    m := t * t
    t -= 1
    if n >= m - t do return {k - (m - n), -k}
    m -= t
    if n >= m - t do return {-k, -k + (m - n)}
    m -= t
    if n >= m - t do return {-k + (m - n), k}
    return {k, k - (m - n - t)}
}

part1 :: proc(input: int) -> int {
    p := spiral(input)
    return abs(p.x) + abs(p.y)
}

get_neighbors :: proc(p: Coord) -> [8]Coord {
    return [8]Coord{
        utils.vec_add(p, Direction.North),
        utils.vec_add(p, Direction.North_East),
        utils.vec_add(p, Direction.East),
        utils.vec_add(p, Direction.South_East),
        utils.vec_add(p, Direction.South),
        utils.vec_add(p, Direction.South_West),
        utils.vec_add(p, Direction.West),
        utils.vec_add(p, Direction.North_West),
    }
}

sum_adjacent :: proc(grid: map[Coord]int, p: Coord) -> int {
    total := 0
    for n in get_neighbors(p) {
        total += grid[n] or_continue
    }

    return max(1, total)
}

part2 :: proc(input: int) -> int {
    grid := make(map[Coord]int, context.temp_allocator)
    last := 0

    for next := 1; last <= input; next += 1 {
        p := spiral(next)
        last = sum_adjacent(grid, p)
        grid[p] = last
    }

    return last
}

import "core:testing"

@(test)
example :: proc(t: ^testing.T) {
    testing.expect_value(t, part1(1), 0)
    testing.expect_value(t, part1(12), 3)
    testing.expect_value(t, part1(23), 2)
    testing.expect_value(t, part1(1024), 31)

    testing.expect_value(t, part2(1), 2)
    testing.expect_value(t, part2(12), 23)
    testing.expect_value(t, part2(23), 25)
    testing.expect_value(t, part2(1024), 1968)
}
