package runner

import "core:fmt"
import "core:os"
import "core:strings"

get_build_output :: proc() -> (string, string) {
    build_output, _ := os.join_path({"build", "odin"}, context.temp_allocator)
    build_output_absolute, _ := os.get_absolute_path(build_output, context.temp_allocator)
    return build_output, build_output_absolute
}

generate_ninja_file_many_targets :: proc(targets: []Odin_Target) {
    build_output, build_output_absolute := get_build_output()

    sb := strings.builder_make(context.temp_allocator)
    ext := get_executable_extension()

    ninja_content := """
        rule odin-build
            command = odin build $in -file -out:$out -vet -export-dependencies:make -export-dependencies-file:$out.d %v
            depfile = $out.d
            deps = gcc
        """

    fmt.sbprintfln(&sb, ninja_content, get_build_option())
    fmt.sbprintln(&sb)

    when ODIN_OS == .Windows do add_pdb := global_build_option == .Debug
    else do add_pdb := false

    for target in targets {
        assert(os.is_absolute_path(target.file_path))
        rel_path, _ := os.get_relative_path(build_output_absolute, target.file_path, context.temp_allocator)
        fmt.sbprintf(&sb, "build %v-%v%v", target.year, target.day, ext)
        if add_pdb do fmt.sbprintf(&sb, " | %v-%v%v", target.year, target.day, ".pdb")
        fmt.sbprintfln(&sb, ": odin-build %v", rel_path)
    }

    ninja_file_path, _ := os.join_path({build_output, "build.ninja"}, context.temp_allocator)
    os.make_directory_all(build_output)

    _ = os.write_entire_file_from_string(ninja_file_path, strings.to_string(sb))
}

generate_ninja_file_single_target :: proc(target: Odin_Target) {
    if target.day != 0 && target.year != 0 {
        generate_ninja_file_many_targets({target})
        return
    }

    ext := get_executable_extension()
    build_output, build_output_absolute := get_build_output()
    sb := strings.builder_make(context.temp_allocator)

    assert(os.is_absolute_path(target.file_path))
    rel_path, _ := os.get_relative_path(build_output_absolute, target.file_path, context.temp_allocator)

    ninja_content := """
        rule odin-build
            command = odin build $in -out:$out -vet -export-dependencies:make -export-dependencies-file:$out.d
            depfile = $out.d
            deps = gcc

        build dummy-%v%v: odin-build %v
        """
    fmt.sbprintfln(&sb, ninja_content, os.base(rel_path), ext, rel_path)

    ninja_file_path, _ := os.join_path({build_output, "build.ninja"}, context.temp_allocator)
    os.make_directory_all(build_output)
    _ = os.write_entire_file_from_string(ninja_file_path, strings.to_string(sb))
}

generate_ninja_file :: proc {
    generate_ninja_file_single_target,
    generate_ninja_file_many_targets,
}

build_ninja :: proc() {
    build_output, _ := os.join_path({"build", "odin"}, context.temp_allocator)
    desc := os.Process_Desc {
        command = {
            "ninja",
            "-C",
            build_output,
            "--quiet",
        },
        stdout = os.stdout,
        stderr = os.stderr,
    }

    process, start_err := os.process_start(desc)
    if start_err != nil {
        fatal_errorf("Failed to execute %v, error: %#v", desc.command[0], start_err)
    }

    state, wait_err := os.process_wait(process)
    if wait_err != nil do fmt.panicf("Failed to wait for process: %v", wait_err)
    if state.exit_code != 0 do os.exit(state.exit_code)
}

needs_ninja :: proc(command: Command) -> bool {
    return command == .Run
}
