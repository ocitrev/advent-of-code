package utils

import "base:runtime"
import "core:fmt"
import "core:io"
import "core:math"

Coord :: struct {
    x: int,
    y: int,
}

Direction :: enum {
    North,
    North_East,
    East,
    South_East,
    South,
    South_West,
    West,
    North_West,
}

Direction_Vector :: [Direction]Coord{
    .North      = Coord{  0, -1 },
    .North_East = Coord{  1, -1 },
    .East       = Coord{  1,  0 },
    .South_East = Coord{  1,  1 },
    .South      = Coord{  0,  1 },
    .South_West = Coord{ -1,  1 },
    .West       = Coord{ -1,  0 },
    .North_West = Coord{ -1, -1 },
}

get_vector_from :: proc(dir: Direction) -> Coord {
    switch dir {
    case .North:        return Direction_Vector[.North]
    case .North_East:   return Direction_Vector[.North_East]
    case .East:         return Direction_Vector[.East]
    case .South_East:   return Direction_Vector[.South_East]
    case .South:        return Direction_Vector[.South]
    case .South_West:   return Direction_Vector[.South_West]
    case .West:         return Direction_Vector[.West]
    case .North_West:   return Direction_Vector[.North_West]
    }

    panic("Invalid")
}

rotate_90_left_vec :: proc(vec: Coord) -> Coord {
    return Coord{x = vec.y, y = -vec.x}
}

rotate_90_right_vec :: proc(vec: Coord) -> Coord {
    return Coord{x = -vec.y, y = vec.x}
}

rotate_90_left_dir :: proc(dir: Direction) -> Direction {
    switch dir {
    case .North:        return .West
    case .North_East:   return .North_West
    case .East:         return .North
    case .South_East:   return .North_East
    case .South:        return .East
    case .South_West:   return .South_East
    case .West:         return .South
    case .North_West:   return .South_West
    }

    panic("Invalid")
}

rotate_90_right_dir :: proc(dir: Direction) -> Direction {
    switch dir {
    case .North:        return .East
    case .North_East:   return .South_East
    case .East:         return .South
    case .South_East:   return .South_West
    case .South:        return .West
    case .South_West:   return .North_West
    case .West:         return .North
    case .North_West:   return .North_East
    }

    panic("Invalid")
}

rotate_90_left :: proc{
    rotate_90_left_vec,
    rotate_90_left_dir,
}

rotate_90_right :: proc{
    rotate_90_right_vec,
    rotate_90_right_dir,
}

vec_add_dir :: proc(a: Coord, dir: Direction, size: int = 1) -> Coord {
    v := get_vector_from(dir)
    return Coord{
        x = a.x + v.x * size,
        y = a.y + v.y * size,
    }
}

vec_add_coord :: proc(a, b: Coord) -> Coord {
    return Coord{a.x + b.x, a.y + b.y}
}

vec_add :: proc{
    vec_add_dir,
    vec_add_coord,
}

vec_sub_coord :: proc(a, b: Coord) -> Coord {
    return Coord{a.x - b.x, a.y - b.y}
}

vec_sub :: proc{
    vec_sub_coord,
}

get_neighbours :: proc(p: Coord) -> (neighbours: [len(Direction)]Coord) {
    #unroll for d,i in Direction {
        neighbours[i] = vec_add(p, d)
    }

    return
}

get_neighbours_cardinal :: proc(p: Coord) -> [4]Coord {
    return [4]Coord{
        vec_add(p, .North),
        vec_add(p, .East),
        vec_add(p, .South),
        vec_add(p, .West),
    }
}

get_neighbours_diagonal :: proc(p: Coord) -> [4]Coord {
    return [4]Coord{
        vec_add(p, .North_East),
        vec_add(p, .South_East),
        vec_add(p, .South_West),
        vec_add(p, .North_West),
    }
}

isqrt :: proc(#any_int n: int) -> int {
    return cast(int)math.sqrt(f64(n))
}

get_digit :: proc(c: union{u8,rune}) -> int {
    switch v in c {
    case u8:
        digit := v - '0'
        return int(digit)
    case rune:
        digit := v - '0'
        return int(digit)
    }

    panic("Invalid")
}

replace_digit :: proc(value, from, to: int) -> int {
    result := 0
    multiplier := 1

    n := value
    for {
        digit := n % 10
        if digit == from do digit = to

        result += digit * multiplier
        multiplier *= 10

        n /= 10
        if n == 0 do break
    }

    return result
}

get_polygonal :: proc(number, sides: int) -> int {
    return ((number * number * (sides - 2)) - number * (sides - 4)) / 2
}

is_polygonal :: proc(number, sides: int) -> bool {
    if number < 0 || sides < 3 do return false

    discriminant := number * (8 * sides - 16) + (sides - 4) * (sides - 4)
    root := isqrt(discriminant)

    // Discriminant must be a perfect square.
    if root * root != discriminant {
        return false
    }

    numerator := root + sides - 4
    denominator := 2 * sides - 4
    return numerator % denominator == 0 && numerator / denominator >= 1
}

custom_formatters: map[typeid]fmt.User_Formatter

@(init)
init_custom_formatters :: proc "contextless" () {
    context = runtime.default_context()
    custom_formatters = make(map[typeid]fmt.User_Formatter)
    fmt.set_user_formatters(&custom_formatters)
    fmt.register_user_formatter(
        type_info_of(Coord).id,
        coord_formatter,
    )
}

@(fini)
delete_custom_formatters :: proc "contextless" () {
    context = runtime.default_context()
    delete(custom_formatters)
}

coord_formatter :: proc(fi: ^fmt.Info, arg: any, verb: rune) -> bool {
    p := cast(^Coord)arg.data

    switch verb {
    case 'v', 's':
        fmt.fmt_int(fi, cast(u64)p.x, true, 8 * size_of(int), 'd')
        io.write_rune(fi.writer, ',', &fi.n)
        fmt.fmt_int(fi, cast(u64)p.y, true, 8 * size_of(int), 'd')
        return true
    }

    return false
}

import "core:testing"

@(test)
rotate_direction_tests :: proc(t: ^testing.T) {
    testing.expect_value(t, rotate_90_left(.North), .West)
    testing.expect_value(t, rotate_90_left(.East), .North)
    testing.expect_value(t, rotate_90_left(.South), .East)
    testing.expect_value(t, rotate_90_left(.West), .South)
    testing.expect_value(t, rotate_90_left(.North_East), .North_West)
    testing.expect_value(t, rotate_90_left(.South_East), .North_East)
    testing.expect_value(t, rotate_90_left(.South_West), .South_East)
    testing.expect_value(t, rotate_90_left(.North_West), .South_West)
    testing.expect_value(t, rotate_90_right(.North), .East)
    testing.expect_value(t, rotate_90_right(.East), .South)
    testing.expect_value(t, rotate_90_right(.South), .West)
    testing.expect_value(t, rotate_90_right(.West), .North)
    testing.expect_value(t, rotate_90_right(.North_East), .South_East)
    testing.expect_value(t, rotate_90_right(.South_East), .South_West)
    testing.expect_value(t, rotate_90_right(.South_West), .North_West)
    testing.expect_value(t, rotate_90_right(.North_West), .North_East)
}

@(test)
triangular_tests :: proc(t: ^testing.T) {
    testing.expect_value(t, is_polygonal( 0, 3), false)
    testing.expect_value(t, is_polygonal( 1, 3), true)
    testing.expect_value(t, is_polygonal( 2, 3), false)
    testing.expect_value(t, is_polygonal( 3, 3), true)
    testing.expect_value(t, is_polygonal( 4, 3), false)
    testing.expect_value(t, is_polygonal( 5, 3), false)
    testing.expect_value(t, is_polygonal( 6, 3), true)
    testing.expect_value(t, is_polygonal( 7, 3), false)
    testing.expect_value(t, is_polygonal( 8, 3), false)
    testing.expect_value(t, is_polygonal( 9, 3), false)
    testing.expect_value(t, is_polygonal(10, 3), true)
    testing.expect_value(t, is_polygonal(11, 3), false)
    testing.expect_value(t, is_polygonal(12, 3), false)
    testing.expect_value(t, is_polygonal(13, 3), false)
    testing.expect_value(t, is_polygonal(14, 3), false)
    testing.expect_value(t, is_polygonal(15, 3), true)
    testing.expect_value(t, is_polygonal(16, 3), false)
    testing.expect_value(t, is_polygonal(17, 3), false)
    testing.expect_value(t, is_polygonal(18, 3), false)
    testing.expect_value(t, is_polygonal(19, 3), false)
    testing.expect_value(t, is_polygonal(20, 3), false)
    testing.expect_value(t, is_polygonal(21, 3), true)

    testing.expect_value(t, get_polygonal(1, 3), 1)
    testing.expect_value(t, get_polygonal(2, 3), 3)
    testing.expect_value(t, get_polygonal(3, 3), 6)
    testing.expect_value(t, get_polygonal(4, 3), 10)
    testing.expect_value(t, get_polygonal(5, 3), 15)
    testing.expect_value(t, get_polygonal(6, 3), 21)
    testing.expect_value(t, get_polygonal(7, 3), 28)
    testing.expect_value(t, get_polygonal(8, 3), 36)
    testing.expect_value(t, get_polygonal(9, 3), 45)
}

@(test)
square_tests :: proc(t: ^testing.T) {
    testing.expect_value(t, is_polygonal( 0, 4), false)
    testing.expect_value(t, is_polygonal( 1, 4), true)
    testing.expect_value(t, is_polygonal( 2, 4), false)
    testing.expect_value(t, is_polygonal( 3, 4), false)
    testing.expect_value(t, is_polygonal( 4, 4), true)
    testing.expect_value(t, is_polygonal( 5, 4), false)
    testing.expect_value(t, is_polygonal( 6, 4), false)
    testing.expect_value(t, is_polygonal( 7, 4), false)
    testing.expect_value(t, is_polygonal( 8, 4), false)
    testing.expect_value(t, is_polygonal( 9, 4), true)
    testing.expect_value(t, is_polygonal(10, 4), false)
    testing.expect_value(t, is_polygonal(11, 4), false)
    testing.expect_value(t, is_polygonal(12, 4), false)
    testing.expect_value(t, is_polygonal(13, 4), false)
    testing.expect_value(t, is_polygonal(14, 4), false)
    testing.expect_value(t, is_polygonal(15, 4), false)
    testing.expect_value(t, is_polygonal(16, 4), true)
    testing.expect_value(t, is_polygonal(17, 4), false)
    testing.expect_value(t, is_polygonal(18, 4), false)
    testing.expect_value(t, is_polygonal(19, 4), false)
    testing.expect_value(t, is_polygonal(20, 4), false)
    testing.expect_value(t, is_polygonal(21, 4), false)
    testing.expect_value(t, is_polygonal(22, 4), false)
    testing.expect_value(t, is_polygonal(23, 4), false)
    testing.expect_value(t, is_polygonal(24, 4), false)
    testing.expect_value(t, is_polygonal(25, 4), true)

    testing.expect_value(t, get_polygonal(1, 4), 1)
    testing.expect_value(t, get_polygonal(2, 4), 4)
    testing.expect_value(t, get_polygonal(3, 4), 9)
    testing.expect_value(t, get_polygonal(4, 4), 16)
    testing.expect_value(t, get_polygonal(5, 4), 25)
    testing.expect_value(t, get_polygonal(6, 4), 36)
    testing.expect_value(t, get_polygonal(7, 4), 49)
    testing.expect_value(t, get_polygonal(8, 4), 64)
    testing.expect_value(t, get_polygonal(9, 4), 81)
}
