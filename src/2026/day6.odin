package day6

import utils "../utils/odin/aoc"
import "core:strconv"
import "core:strings"
import "core:container/queue"

INPUT :: #load("../../inputs/2026/day6.txt", string)

main :: proc() {
    // https://adventofcode.com/2026/day/6
    utils.print_title(2026, 6, "Obscured Airfield")

    m := utils.monitor_start()
    defer utils.monitor_end(m)

    input := strings.trim_right(INPUT, "\n")

    part1 := part1(input)
    utils.print_ans(.Part1, part1)
    assert(397 == part1)

    part2 := part2(input, 2026, {47, 30}, {29, 59}, {56, 35})
    utils.print_ans(.Part2, part2)
    // assert( == part2)
}

IntSet :: map[int]struct{}
Lights :: map[int]IntSet

add_light :: proc(lights: ^Lights, from, to: int) {
    set, found := lights[from]
    if !found do set = make(IntSet)
    set[to] = {}
    lights[from] = set

    set, found = lights[to]
    if !found do set = make(IntSet)
    set[from] = {}
    lights[to] = set
}

Distances :: map[int]int

get_distances :: proc(lights: Lights, from: int) -> Distances {
    distances := make(Distances)

    q: queue.Queue(int)
    queue.init(&q)

    distances[from] = 0
    queue.push_back(&q, from)

    for queue.len(q) != 0 {
        next := queue.pop_front(&q)

        for e in lights[next] {
            if e in distances do continue
            distances[e] = distances[next] + 1
            queue.push_back(&q, e)
        }
    }

    return distances
}

part1 :: proc(input: string) -> int {
    context.allocator = context.temp_allocator

    lights := make(Lights)

    for line in strings.split_lines(input) {

        parts := strings.split(line, "-")
        from, _ := strconv.parse_int(parts[0])

        for to in strings.split(parts[1], ",") {
            to, _ := strconv.parse_int(to)
            add_light(&lights, from, to)
        }
    }

    corners := [4]int{}
    last := 0

    for k,v in lights {
        if len(v) == 2 {
            corners[last] = k
            last += 1
        }
    }

    distances := [?]Distances{
        get_distances(lights, corners[0]),
        get_distances(lights, corners[1]),
        get_distances(lights, corners[2]),
        get_distances(lights, corners[3]),
    }

    for k,_ in lights {
        d0 := distances[0][k]
        d1 := distances[1][k]
        d2 := distances[2][k]
        d3 := distances[3][k]

        if d0 == d1 && d1 == d2 && d2 == d3 {
            return k
        }
    }

    return 0
}

Coord :: struct {
    x: int,
    y: int,
}

flip_grid :: proc(grid: ^map[int]Coord, size: int) {
    for id,pos in grid {
        grid[id] = Coord{
            x = size - pos.x,
            y = pos.y,
        }
    }
}

rotate_grid :: proc(grid: ^map[int]Coord, size: int) {
    for id,pos in grid {
        grid[id] = Coord{
            x = pos.y,
            y = size - pos.x,
        }
    }
}

part2 :: proc(input: string, target: int, id_1, id_2, id_3: Coord) -> struct{int,int} {
    context.allocator = context.temp_allocator

    lights := make(Lights)

    for line in strings.split_lines(input) {

        parts := strings.split(line, "-")
        from, _ := strconv.parse_int(parts[0])

        for to in strings.split(parts[1], ",") {
            to, _ := strconv.parse_int(to)
            add_light(&lights, from, to)
        }
    }

    corners := [4]int{}
    last := 0

    for k,v in lights {
        if len(v) == 2 {
            corners[last] = k
            last += 1
        }
    }

    knowns :=  make(map[int]Coord)
    knowns[1] = id_1
    knowns[2] = id_2
    knowns[3] = id_3

    corner_a := corners[0]
    corner_b, size: int
    distances_from_a := get_distances(lights, corner_a)
    d1 := distances_from_a[corners[1]]
    d2 := distances_from_a[corners[2]]

    if d1 < d2 {
        corner_b = corners[1]
        size = d1
    } else {
        corner_b = corners[2]
        size = d2
    }

    distances_from_b := get_distances(lights, corner_b)
    grid := make(map[int]Coord)

    for n in knowns {
        node_x := (distances_from_a[n] - distances_from_b[n] + size) / 2
        node_y := distances_from_a[n] - node_x
        grid[n] = Coord{node_x, node_y}
    }

    target_x := (distances_from_a[target] - distances_from_b[target] + size) / 2
    target_y := distances_from_a[target] - target_x
    grid[target] = Coord{target_x, target_y}


    for _ in 0..<2 {
        for _ in 0..<4 {
            offset: Coord
            need_offset := true
            found := true

            for id,pos in knowns {
                if need_offset {
                    offset.x = pos.x - grid[id].x
                    offset.y = pos.y - grid[id].y
                    need_offset = false
                }

                if pos.x - grid[id].x != offset.x do found = false
                if pos.y - grid[id].y != offset.y do found = false
            }

            if found {
                assert(!need_offset)
                t := grid[target]
                return {t.x + offset.x, t.y + offset.y}
            }

            rotate_grid(&grid, size)
        }

        flip_grid(&grid, size)
    }

    panic("Not found")
}

import "core:testing"

@(test)
example :: proc(t: ^testing.T) {

    example := """
        7-8
        6-9,8
        1-4,6
        5-7,6,2
        9-2,4
        3-1
        8-3
        """

    testing.expect_value(t, part1(example), 6)
    testing.expect_value(t, part2(example, 7, {11, 20}, {10, 22}, {12, 20}), {12, 22})
}
