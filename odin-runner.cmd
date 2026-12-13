@echo off

set BUILD_DIR="%~dp0build\odin"
set RUNNER_EXE="%~dp0build\odin\runner.exe"

if not exist %BUILD_DIR% mkdir %BUILD_DIR%
if not exist %RUNNER_EXE% (
    odin build "%~dp0src\utils\odin\runner" -o:speed -out:%RUNNER_EXE%
)

%RUNNER_EXE% %*
