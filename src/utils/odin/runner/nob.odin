package runner

import "core:fmt"
import "core:os"
import "core:time"

get_file_timestamp :: proc(file_path: string) -> (result: i64, err: os.Error) {
    file_time := os.last_write_time_by_name(file_path) or_return
    return time.time_to_unix_nano(file_time), nil
}

needs_rebuild :: proc(target_path: string) -> (result: bool, err: os.Error) {
    this_package := os.dir(get_current_file_path())

    w := os.walker_create(this_package)
    defer os.walker_destroy(&w)

    ts_target := get_file_timestamp(target_path) or_return
    for info in os.walker_walk(&w) {
        _ = os.walker_error(&w) or_return
        ts := get_file_timestamp(info.fullpath) or_return

        if ts > ts_target {
            return true, nil
        }
    }

    return false, nil
}

get_current_file_path :: proc(loc := #caller_location) -> string {
    return loc.file_path
}

// fortement inspiré de https://github.com/tsoding/nob.h
rebuild_self_if_needed :: proc() {
    this_exe, _ := os.get_executable_path(context.temp_allocator)

    rebuild, build_err := needs_rebuild(this_exe)
    if build_err != nil {
        fatal_errorf("needs_rebuild failed: %#v", build_err)
    }

    if !rebuild do return
    old_exe := fmt.tprintf("%v.old", this_exe)
    if err := os.rename(this_exe, old_exe); err != nil {
        fatal_errorf("os.rename failed: %#v", err)
    }

    exit_code := build_this_package(this_exe)

    if exit_code == 0 {
        relaunch_self(this_exe)
    } else {
        if err := os.rename(old_exe, this_exe); err != nil {
            fatal_errorf("os.rename failed: %#v", err)
        }
        os.exit(exit_code)
    }
}

build_this_package :: proc(target_path: string) -> int {
    this_file := get_current_file_path()

    command := []string{
        "odin",
        "build",
        os.dir(this_file),
        fmt.tprintf("-out:%v", target_path),
    }

    desc := os.Process_Desc {
        command = command,
        stdin = nil,
        stdout = os.stdout,
        stderr = os.stderr,
    }

    process, start_err := os.process_start(desc)
    if start_err != nil {
        fmt.eprintfln("Failed to execute %v, error: %#v", desc.command[0], start_err)
        return 1
    }

    state, wait_err := os.process_wait(process)
    if wait_err != nil {
        fmt.eprintfln("Failed to wait for process: %v", wait_err)
        return 1
    }

    return state.exit_code
}

relaunch_self :: proc(exe_path: string) {
    command := make([dynamic]string, context.temp_allocator)
    append(&command, exe_path)
    append(&command, ..os.args[1:])

    desc := os.Process_Desc {
        command = command[:],
        stdin = nil,
        stdout = os.stdout,
        stderr = os.stderr,
    }

    process, start_err := os.process_start(desc)
    if start_err != nil {
        fatal_errorf("Failed to execute %v, error: %#v", exe_path, start_err)
    }

    state, wait_err := os.process_wait(process)
    if wait_err != nil do fatal_errorf("Failed to execute: %v", wait_err)
    os.exit(state.exit_code)
}
