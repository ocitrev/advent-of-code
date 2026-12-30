package runner

import "base:runtime"
import "core:fmt"
import "core:os"
import "core:slice"
import "core:strconv"
import "core:strings"
import "core:text/match"
import "core:time"

Command :: enum {
    Run,
    Test,
    Check,
}

Runner_Error :: enum {
    Invalid_Argument,
}

Error :: union {
    Runner_Error,
    runtime.Allocator_Error,
    os.Error,
}

main :: proc() {
    switch err in main_with_errors() {
    case nil:
        os.exit(0)
    case Runner_Error:
        fmt.eprintfln("ERROR: Invalid argument")
    case os.Error, runtime.Allocator_Error:
        fmt.eprintfln("ERROR: %#v", err)
    }

    os.exit(1)
}

main_with_errors :: proc() -> (err: Error) {
    rebuild_self_if_needed() or_return

    if len(os.args) < 2 {
        print_usage()
        return
    }

    command := os.args[1]

    switch command {
    case "run":
        run_command(os.args[2:], .Run) or_return
    case "test":
        run_command(os.args[2:], .Test) or_return
    case "check":
        run_command(os.args[2:], .Check) or_return
    case "help":
        print_usage()
    case:
        print_usage()
        os.exit(1)
    }

    return
}

global_build_option := Build_Mode.Debug

Odin_Target :: struct {
    year: int,
    day: int,
    file_path: string,
}

@(require_results)
get_year :: proc() -> int {
    now := time.now()
    year, _, _ := time.date(now)
    return year
}

@(require_results)
parse_puzzle_file_path :: proc(file_path: string, allocator := context.temp_allocator) -> (result: Odin_Target, ok: bool) {
    if os.is_absolute_path(file_path) {
        result.file_path = strings.clone(file_path, allocator)
    } else {
        result.file_path, _ = os.get_absolute_path(file_path, allocator)
    }

    pattern := match.pattern_case_insensitive("[/\\](%d+)[/\\]day(%d+)%.odin", allocator=allocator)
    matcher := match.matcher_init(file_path, pattern)
    _ = match.matcher_match(&matcher) or_return
    result.year = strconv.parse_int(match.matcher_capture(&matcher, 0)) or_else 0
    result.day = strconv.parse_int(match.matcher_capture(&matcher, 1)) or_else 0
    return result, true
}

@(require_results)
parse_utils_file_path :: proc(file_path: string) -> (result: Odin_Target, ok: bool) {
    switch d := os.dir(file_path); os.base(d) {
    case "runner", "aoc":
        ok = true
        result.file_path, _ = os.get_absolute_path(d, context.temp_allocator)
    }

    return
}

@(require_results)
parse_arguments :: proc(args: []string) -> (target: Odin_Target, err: Error) {
    for arg in args {
        switch arg {
        case "-h":
            print_run_usage()
            os.exit(1)
        case "--help":
            print_run_usage()
            os.exit(1)
        case "-r", "--release":
            global_build_option = .Release
            continue
        }

        if v, ok := strconv.parse_int(arg); ok {
            if v > 1900 {
                if target.year == 0 {
                    target.year = v
                } else {
                    err = Runner_Error.Invalid_Argument
                    return
                }
            } else if target.day == 0 {
                target.day = v
            } else {
                err = Runner_Error.Invalid_Argument
                return
            }
        } else if target, ok = parse_puzzle_file_path(arg); !ok {
            target, ok = parse_utils_file_path(arg)

            if !ok {
                err = Runner_Error.Invalid_Argument
                return
            }
        }
    }

    if target.day != 0 && len(target.file_path) == 0 {
        if target.year == 0 do target.year = get_year()
        parts := []string{"src", fmt.tprint(target.year), fmt.tprintf("day%v.odin", target.day)}
        target.file_path, _ = os.join_path(parts[:], context.temp_allocator)
        target.file_path, _ = os.get_absolute_path(target.file_path, context.temp_allocator)
    }

    return
}

@require_results
run_command :: proc(args: []string, command: Command) -> (err: Error) {
    target := parse_arguments(args) or_return

    if len(target.file_path) == 0 {
        if target.year == 0 && target.day == 0 {
            run_command_all(command) or_return
            return
        }

        if target.day == 0 {
            run_command_year(command, target.year) or_return
            return
        }
    }

    if needs_ninja(command) {
        generate_ninja_file(target) or_return
        build_ninja() or_return
    }

    run_command_target(command, target) or_return
    return
}

Run_Option :: enum {
    None,
    Batch,
}

@require_results
run_command_target :: proc(command: Command, target: Odin_Target, run_option := Run_Option.None) -> (err: Error) {
    switch command {
    case .Run:
        execute_day(target, run_option) or_return
    case .Check:
        check_day(target) or_return
    case .Test:
        test_day(target) or_return
    }

    return
}

sort_targets :: proc(targets: []Odin_Target) {
    slice.sort_by(targets, proc(a, b: Odin_Target) -> bool {
        if a.year < b.year do return true
        if a.year > b.year do return false
        return a.day < b.day
    })
}

run_command_all :: proc(command: Command) -> (err: Error) {
    w := os.walker_create("src")
    defer os.walker_destroy(&w)

    targets := make([dynamic]Odin_Target, context.temp_allocator)

    for info in os.walker_walk(&w) {
        if path, walk_err := os.walker_error(&w); err != nil {
            fmt.eprintfln("failed walking %s: %s", path, walk_err)
            continue
        }

        if !strings.has_suffix(info.fullpath, ".odin") do continue
        target := parse_puzzle_file_path(info.fullpath) or_continue
        append(&targets, target)
    }

    sort_targets(targets[:])

    if needs_ninja(command) {
        generate_ninja_file(targets[:]) or_return
        build_ninja() or_return
    }

    for target in targets {
        run_command_target(command, target, .Batch) or_return
    }

    return
}

run_command_year :: proc(command: Command, year: int) -> (err: Error) {
    start_dir, _ := os.join_path({"src", fmt.tprint(year)}, context.temp_allocator)
    w := os.walker_create(start_dir)
    defer os.walker_destroy(&w)

    targets := make([dynamic]Odin_Target, context.temp_allocator)

    for info in os.walker_walk(&w) {
        if path, walk_err := os.walker_error(&w); err != nil {
            fmt.eprintfln("failed walking %s: %s", path, walk_err)
            continue
        }

        if !strings.has_suffix(info.fullpath, ".odin") do continue
        target := parse_puzzle_file_path(info.fullpath) or_continue
        append(&targets, target)
    }

    sort_targets(targets[:])

    if needs_ninja(command) {
        generate_ninja_file(targets[:]) or_return
        build_ninja() or_return
    }

    for target in targets {
        run_command_target(command, target, .Batch) or_return
    }

    return
}

@(require_results)
get_executable_extension :: proc() -> string {
    when ODIN_OS == .Windows {
        return ".exe"
    } else {
        return ""
    }
}

execute_day :: proc(target: Odin_Target, run_option: Run_Option) -> (err: Error) {
    if target.year == 0 && target.day == 0 {
        fmt.println("WARNING: Nothing to run")
        return
    }

    parts := []string{
        "build",
        "odin",
        fmt.tprintf("%v-%v%v", target.year, target.day, get_executable_extension()),
    }

    exe_path := os.join_path(parts[:], context.temp_allocator) or_return
    run_exe(exe_path, run_option) or_return
    return
}

test_day :: proc(target: Odin_Target) -> (err: Error) {
    command := []string{
        "odin",
        "test",
        target.file_path,
        "-define:ODIN_TEST_LOG_LEVEL=warning",
        "-file",
    }

    if target.year == 0 && target.day == 0 {
        command, _ = slice.split_last(command)
    }

    desc := os.Process_Desc {
        command = command,
        stdout = os.stdout,
        stderr = os.stderr,
    }

    process := os.process_start(desc) or_return
    _ = os.process_wait(process) or_return
    return
}

check_day :: proc(target: Odin_Target) -> (err: Error) {
    command := []string{
        "odin",
        "check",
        target.file_path,
        "-vet",
        "-strict-style",
        "-file",
    }

    if target.year == 0 && target.day == 0 {
        command, _ = slice.split_last(command)
    }

    desc := os.Process_Desc {
        command = command,
        stdin = nil,
        stdout = os.stdout,
        stderr = os.stderr,
    }

    process := os.process_start(desc) or_return
    _ = os.process_wait(process) or_return
    return
}

Build_Mode :: enum {
    Debug,
    Release,
}

@(require_results)
get_build_option :: proc() -> string {
    switch global_build_option {
    case .Debug:
        return "-debug"
    case .Release:
        return "-o:speed"
    }

    return {}
}

run_exe :: proc(exe_path: string, option: Run_Option) -> (err: Error) {
    desc := os.Process_Desc {
        command = {exe_path},
        stdout = os.stdout,
        stderr = os.stderr,
    }

    if option == .Batch do os.set_env("AOC_BATCH", "1")
    defer if option == .Batch do os.unset_env("AOC_BATCH")

    process := os.process_start(desc) or_return
    _ = os.process_wait(process) or_return
    return
}

print_usage :: proc() {
    usage := """
    Usage: %v command

    command:
       run          Build and run Odin solutions
       test         Execute tests for Odin solutions
       check        Run Odin's checks
       help         Print help
    """

    fmt.printfln(usage, os.stem(os.args[0]))
}

print_run_usage :: proc() {
    usage := """
    Usage: %v run (<file-path> | <day> [year]) [flags]

    flags:
       -h,--help    Print help
    """

    fmt.printfln(usage, os.stem(os.args[0]))
}
