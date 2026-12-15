package day3

import utils "../utils/odin/aoc"
import "core:fmt"
import "core:strings"

INPUT :: #load("../../inputs/2015/day3.txt", string)

main :: proc() {
    // https://adventofcode.com/2015/day/3
    utils.print_title(2015, 3, "Perfectly Spherical Houses in a Vacuum")

    m := utils.monitor_start()
    defer utils.monitor_end(m)

    input := strings.trim_right(INPUT, "\n")

    part1 := part1(input)
    utils.print_ans(.Part1, part1)
    assert(2572 == part1)

    part2 := part2(input)
    utils.print_ans(.Part2, part2)
    assert(2631 == part2)
}

part1 :: proc(path: string) -> int {
    pos := Coord{}
    visited := make(map[Coord]struct{}, context.temp_allocator)
    visited[pos] = {}

    for c in path {
        move(&pos, c)
        visited[pos] = {}
    }

    return len(visited)
}

Player :: enum {
    Player1,
    Player2,
    Count
}

next_player :: proc(player: Player) -> Player {
    switch (player) {
    case .Player1:
        return .Player2
    case .Player2:
        return .Player1
    case .Count:
    }

    panic("Invalid")
}

part2 :: proc(path: string) -> int {
    visited := make(map[Coord]struct{}, context.temp_allocator)
    pos := [Player.Count]Coord{}
    player := Player.Player1
    visited[pos[player]] = {}

    for c in path {
        player = next_player(player)
        move(&pos[player], c)
        visited[pos[player]] = {}
    }

    return len(visited)
}

Coord :: struct {
    x: int,
    y: int,
}

move :: proc(pos: ^Coord, dir: rune) {
    switch dir {
    case '>':
        pos.x += 1
    case '<':
        pos.x -= 1
    case '^':
        pos.y -= 1
    case 'v':
        pos.y += 1
    case:
        panic("Invalid move direction")
    }
}

import "core:testing"

@(test)
example :: proc(t: ^testing.T) {
    testing.expect_value(t, part1(">"), 2)
    testing.expect_value(t, part1("^>v<"), 4)
    testing.expect_value(t, part1("^v^v^v^v^v"), 2)

    testing.expect_value(t, part2(">"), 2)
    testing.expect_value(t, part2("^>v<"), 3)
    testing.expect_value(t, part2("^v^v^v^v^v"), 11)
}
