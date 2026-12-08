package day3

import utils "../utils/odin/aoc"

INPUT :: #load("../../inputs/2026/day3.txt", string)

main :: proc() {
    // https://adventofcode.com/2026/day/3
    utils.print_title(2026, 3, "Foggy Forest")

    m := utils.monitor_start()
    defer utils.monitor_end(m)

    part1 := part1(INPUT)
    utils.print_ans(.Part1, part1)
    assert(306 == part1)

    part2 := part2(INPUT)
    utils.print_ans(.Part2, part2)
    assert(1254 == part2)
}

Point :: struct {
    x: int,
    y: int,
}

GridData :: map[Point]struct{}
Grid :: struct {
    data: GridData,
    width: int,
    height: int,
}

grid_delete :: proc(grid: ^Grid) {
    delete(grid.data)
    grid.data = nil
}

parse_grid :: proc(input: string) -> Grid {
    data := make(GridData)

    w := 0
    x := 0
    y := 0
    for c in input {
        switch c {
        case '\r':
            continue
        case '\n':
            x = 0
            y += 1
            continue
        case '#':
            data[Point{x,y}] = {}
        }

        x += 1
        w = max(w, x)
    }

    if x != 0 do y += 1
    return Grid{data, w, y}
}

count_squares :: proc(grid: Grid) -> int {
    total := 0

    for a in grid.data {
        max_size := min(grid.width - 1 - a.x, grid.height - 1 - a.y)

        for s in 1..=max_size {
            b := Point{a.x + s, a.y    }
            c := Point{a.x + s, a.y + s}
            d := Point{a.x    , a.y + s}

            if b in grid.data && c in grid.data && d in grid.data {
                total += 1
            }
        }
    }

    return total
}

part1 :: proc(input: string) -> int {
    grid := parse_grid(input)
    defer grid_delete(&grid)
    return count_squares(grid)
}

count_rotated_squares :: proc(grid: Grid) -> int {
    total := 0

    for a in grid.data {
        max_x := min(grid.width - 1 - a.x, grid.height - 1 - a.y)

        for x in 1..=max_x {
            max_y := min(a.x, grid.height - 1 - a.y - x)

            for y in 0..=max_y {

                b := Point{a.x + x    , a.y + y    }
                c := Point{a.x + x - y, a.y + y + x}
                d := Point{a.x - y    , a.y + x    }

                if b in grid.data && c in grid.data && d in grid.data {
                    total += 1
                }
            }
        }
    }

    return total
}

part2 :: proc(input: string) -> int {
    grid := parse_grid(input)
    defer grid_delete(&grid)
    return count_rotated_squares(grid)
}

import "core:testing"

@(test)
square_1 :: proc(t: ^testing.T) {
    grid1 := """
        #...#
        .....
        .....
        .....
        #...#
        """

    grid2 := """
        .#..#
        .....
        .....
        .#..#
        .....
        """

    grid3 := """
        .....
        .....
        .##..
        .##..
        .....
        """

    grid4 := """
        #.###
        .##.#
        ##.##
        .#.#.
        .##.#
        """


    testing.expect_value(t, part1(grid1), 1)
    testing.expect_value(t, part1(grid2), 1)
    testing.expect_value(t, part1(grid3), 1)
    testing.expect_value(t, part1(grid4), 1)
    testing.expect_value(t, part2(grid1), 1)
}

@(test)
square_2 :: proc(t: ^testing.T) {
    grid1 := """
        #..#
        .##.
        .##.
        #..#
        """

    grid2 := """
        #...#
        .....
        ..#.#
        .....
        #.#.#
        """

    grid3 := """
        #...#..
        .......
        ..#...#
        .......
        #...#..
        .......
        ..#...#
        """

    grid4 := """
        .##..
        .##.#
        .....
        #.##.
        ..##.
        """

    testing.expect_value(t, part1(grid1), 2)
    testing.expect_value(t, part1(grid2), 2)
    testing.expect_value(t, part1(grid3), 2)
    testing.expect_value(t, part1(grid4), 2)
}

@(test)
square_others :: proc(t: ^testing.T) {
    grid_5 := """
        #.#.#
        .....
        #.#.#
        .....
        #.#.#
        """
    testing.expect_value(t, part1(grid_5), 5)

    grid_30 := """
        #####
        #####
        #####
        #####
        #####
        """
    testing.expect_value(t, part1(grid_30), 30)
}

@(test)
rotated_squares_1 :: proc(t: ^testing.T) {
    grid1 := """
        #...#
        .....
        .....
        .....
        #...#
        """

    grid2 := """
        .#...
        ....#
        .....
        #....
        ...#.
        """

    grid3 := """
        ..#..
        .....
        #...#
        .....
        ..#..
        """

    grid4 := """
        ....#..
        .......
        #......
        .......
        ......#
        .......
        ..#....
        """

    testing.expect_value(t, part2(grid1), 1)
    testing.expect_value(t, part2(grid2), 1)
    testing.expect_value(t, part2(grid3), 1)
    testing.expect_value(t, part2(grid4), 1)
}

@(test)
rotated_squares_6 :: proc(t: ^testing.T) {
    grid1 := """
        #..#..#
        .......
        .......
        #..#..#
        .......
        .......
        #..#..#
        """

    grid2 := """
        ..#....
        ....#..
        .#....#
        ...#...
        #....#.
        ..#....
        ....#..
        """

    testing.expect_value(t, part2(grid1), 6)
    testing.expect_value(t, part2(grid2), 6)
}

@(test)
rotated_squares_others :: proc(t: ^testing.T) {
    grid_5 := """
        #.###
        .##.#
        ##.##
        .#.#.
        .##.#
        """

    grid_196 := """
        #######
        #######
        #######
        #######
        #######
        #######
        #######
        """

    testing.expect_value(t, part2(grid_5), 5)
    testing.expect_value(t, part2(grid_196), 196)
}
