#requires -version 7

$build_dir = Join-Path $PSScriptRoot build odin
$runner_exe = Join-Path $build_dir runner
$null = mkdir $build_dir -erroraction ignore

if ($IsWindows) {
    $runner_exe += '.exe'
}

if (-not (Test-Path $runner_exe)) {
    $runner_path = Join-Path $PSScriptRoot src utils odin runner
    odin build $runner_path -o:speed "-out:$runner_exe"
}

& $runner_exe @args
