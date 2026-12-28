package runner

import "core:fmt"
import "core:os"
import "core:strings"
import "core:slice"

generate_ninja_file :: proc(targets: []Odin_Target) {
    build_output, _ := os.join_path({"build", "odin"}, context.temp_allocator)
    build_output_absolute, _ := os.get_absolute_path(build_output, context.temp_allocator)
    utils_aoc, _ := os.join_path({"src", "utils", "odin", "aoc"}, context.temp_allocator)
    utils_aoc_absolute, _ := os.get_absolute_path(utils_aoc, context.temp_allocator)
    utils_aoc_relative, _ := os.get_relative_path(build_output_absolute, utils_aoc_absolute, context.temp_allocator)

    sb := strings.builder_make(context.temp_allocator)

    when ODIN_OS == .Windows do ext := ".exe"
    else do ext := ""

    ninja_content := """
        aoc_utils = %v

        rule odin-build
            command = odin build $in -file -out:$out %v
        """

    fmt.sbprintfln(&sb, ninja_content, utils_aoc_relative, get_build_option())
    fmt.sbprintln(&sb)

    by_years := make(map[int][dynamic]int, context.temp_allocator)
    for target in targets {
        days, found := by_years[target.year]

        if !found {
            days = make([dynamic]int, context.temp_allocator)
        }

        append(&days, target.day)
        by_years[target.year] = days
    }

    years := make([dynamic]int, context.temp_allocator)
    for y in by_years {
        append(&years, y)
        days := by_years[y]
        slice.sort(days[:])
        by_years[y] = days
    }
    slice.sort(years[:])

    fmt.sbprint(&sb, "build all: phony")
    for y in years {
        fmt.sbprintf(&sb, " %v", y)
    }

    fmt.sbprintln(&sb)

    for y in years {
        days := by_years[y]
        fmt.sbprintf(&sb, "build %v: phony", y)

        for d in days {
            fmt.sbprintf(&sb, " %v-%v%v", y, d, ext)
        }

        fmt.sbprintln(&sb)
    }

    // ajoute les dependences
    fmt.sbprint(&sb, "build aoc-dep: phony")
    w := os.walker_create("src/utils/odin/aoc")
    defer os.walker_destroy(&w)
    for info in os.walker_walk(&w) {
        if _, err := os.walker_error(&w); err != nil do continue
        rel_path, _ := os.get_relative_path(utils_aoc_absolute, info.fullpath, context.temp_allocator)
        fmt.sbprintf(&sb, " $aoc_utils%v%v", os.Path_Separator, rel_path)
    }
    fmt.sbprintln(&sb)

    is_debug := global_build_option == .Debug

    for target in targets {
        assert(os.is_absolute_path(target.file_path))
        rel_path, err := os.get_relative_path(build_output_absolute, target.file_path, context.temp_allocator)
        if err != nil {
            fatal_errorf("get_relative_path: %v", err)
        }
        target_name := fmt.tprintf("%v-%v%v", target.year, target.day, ext)

        fmt.sbprintf(&sb, "build %v", target_name)

        if is_debug {
            pdb_name := fmt.tprintf("%v-%v%v", target.year, target.day, ".pdb")
            fmt.sbprintf(&sb, " | %v", pdb_name)
        }

        fmt.sbprintf(&sb, ": odin-build %v | aoc-dep", rel_path)
        fmt.sbprintfln(&sb, " ..{0}..{0}inputs{0}%v{0}day%v.txt", os.Path_Separator, target.year, target.day)
    }

    ninja_file_path, _ := os.join_path({build_output, "build.ninja"}, context.temp_allocator)
    os.make_directory_all(build_output)

    _ = os.write_entire_file_from_string(ninja_file_path, strings.to_string(sb))
}

build_ninja :: proc(target_name := "") {
    build_output, _ := os.join_path({"build", "odin"}, context.temp_allocator)
    desc := os.Process_Desc {
        command = {
            "ninja",
            "-C",
            build_output,
            "--quiet",
            target_name,
        },
        stdout = os.stdout,
        stderr = os.stderr,
    }

    if len(target_name) == 0 {
        desc.command, _ = slice.split_last(desc.command)
    }

    process, start_err := os.process_start(desc)
    if start_err != nil {
        fatal_errorf("Failed to execute %v, error: %#v", desc.command[0], start_err)
    }

    state, wait_err := os.process_wait(process)
    if wait_err != nil do fmt.panicf("Failed to wait for process: %v", wait_err)
    if state.exit_code != 0 do os.exit(state.exit_code)
}
