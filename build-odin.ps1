#!/usr/bin/env pwsh
#requires -version 7

[cmdletbinding(DefaultParameterSetName='run')]
param(
    [parameter(Position=0, ParameterSetName='run')]
    $Run,

    [parameter(ParameterSetName='run')]
    [Alias('R')]
    [switch]$Release,

    [parameter(Position=0, Mandatory=$true, ParameterSetName='test')]
    [string]$Test,

    [parameter(Position=0, Mandatory=$true, ParameterSetName='check')]
    [string]$Check
)

set-strictmode -v latest
$ErrorActionPreference = 'stop'

function BuildAndRun
{
    param(
        [string]$File
    )

    $mode = if ($Release) { '-o:speed' } else { '-debug' }
    $hash = get-filehash $File | select -exp hash
    $hash = "$mode-$hash"

    $year = Split-Path -Leaf (Split-Path -Parent $File)
    $day = if ([io.path]::GetFileNameWithoutExtension($File) -match '\d+$') {
        $matches[0]
    }

    $buildDir = join-path $PSScriptRoot build odin

    if ($IsWindows) {
        $exe = join-path $buildDir "$year-$day.exe"
        $lastBuild = "${exe}:last-build"
    } else {
        $exe = join-path $buildDir "$year-$day"
        $lastBuild = "${exe}.last-build"
    }

    $null = New-Item -Type Directory $buildDir -ErrorAction Ignore

    if (test-path $exe) {
        $prev = try { get-content $lastBuild } catch { $null }
        $needBuild = $hash -ne $prev
    } else {
        $needBuild = $true
    }

    if ($needBuild)
    {
        $odinArgs = @(
            'build'
            $File
            '-file'
            "-out:$exe"
            $mode
        )

        write-verbose "odin $($odinArgs -join ' ')"
        odin @odinArgs

        if ($lastexitcode -ne 0) {
            return
        }

        Set-Content -Path $lastBuild -Value $hash -NoNewLine
    }

    & $exe
}

if ($PSCmdLet.ParameterSetName -eq 'run')
{
    $year = 2026
    if ($Run -is [int]) {
        BuildAndRun "src/$year/day$Run.odin"
    } elseif ($Run) {
        BuildAndRun $Run
    } else {
        get-childitem src/day*.odin -rec | % {
            BuildAndRun $_
        }
    }
}
elseif ($PSCmdLet.ParameterSetName -eq 'test')
{
    $odinArgs = @(
        'test'
        $Test
        '-file'
        '-define:ODIN_TEST_LOG_LEVEL=warning'
    )
    write-verbose "odin $($odinArgs -join ' ')"
    odin @odinArgs
    exit $lastexitcode
}
elseif ($PSCmdLet.ParameterSetName -eq 'check')
{
    $odinArgs = @(
        'check'
        $Check
        '-file'
        '-vet'
        '-strict-style'
    )
    write-verbose "odin $($odinArgs -join ' ')"
    odin @odinArgs
    exit $lastexitcode
}
