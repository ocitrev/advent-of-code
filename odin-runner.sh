#!/usr/bin/env bash

build_dir="build/odin"
runner_exe="$build_dir/runner"

mkdir -p "$build_dir" &>/dev/null

[[ -f "$runner_exe" ]] || odin build src/utils/odin/runner -o:speed "-out:$runner_exe"

$runner_exe "$@"
