param(
    [Parameter(Mandatory = $true)]
    [string]$GodotExecutable,
    [Parameter(Mandatory = $true)]
    [string]$PythonExecutable
)

$ErrorActionPreference = "Stop"
$projectRoot = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot "..")).Path
$buildDirectory = Join-Path $projectRoot "build"
$buildExecutable = Join-Path $buildDirectory "IndieFighter-Offline-Playtest.exe"
$importLog = Join-Path $projectRoot ".godot\release-import.log"
$testLog = Join-Path $projectRoot ".godot\release-test.log"
$exportLog = Join-Path $projectRoot ".godot\release-export.log"
$playtestProcess = $null

if (-not (Test-Path -LiteralPath $GodotExecutable -PathType Leaf)) {
    throw "Godot executable not found: $GodotExecutable"
}
if (-not (Test-Path -LiteralPath $PythonExecutable -PathType Leaf)) {
    throw "Python executable not found: $PythonExecutable"
}

Push-Location $projectRoot
try {
    # A clean checkout has no .godot class/import cache. Initialize it before
    # parsing tests so registered GDScript classes and new textures resolve.
    $importArguments = @(
        "--headless",
        "--editor",
        "--path", ('"{0}"' -f $projectRoot),
        "--import",
        "--quit",
        "--log-file", ('"{0}"' -f $importLog)
    )
    $importProcess = Start-Process -FilePath $GodotExecutable -ArgumentList $importArguments -Wait -PassThru -WindowStyle Hidden
    if ($importProcess.ExitCode -ne 0) {
        throw "Godot import initialization exited with code $($importProcess.ExitCode)"
    }

    $testArguments = @(
        "--headless",
        "--path", ('"{0}"' -f $projectRoot),
        "--scene", "res://tests/desync/test_runner.tscn",
        "--quit-after", "600",
        "--log-file", ('"{0}"' -f $testLog)
    )
    $testProcess = Start-Process -FilePath $GodotExecutable -ArgumentList $testArguments -Wait -PassThru -WindowStyle Hidden
    if ($testProcess.ExitCode -ne 0) {
        throw "Godot test runner exited with code $($testProcess.ExitCode)"
    }
    $testOutput = Get-Content -LiteralPath $testLog -Raw
    if ($testOutput -notmatch "ALL HEADLESS TESTS PASSED" -or $testOutput -match "SCRIPT ERROR") {
        throw "Godot test log did not contain a clean completion marker"
    }

    & $PythonExecutable "tools/lint_no_native_physics.py"
    if ($LASTEXITCODE -ne 0) { throw "Native-physics lint failed" }
    & $PythonExecutable "tools/lint_sprite_palette.py" --tracked-only
    if ($LASTEXITCODE -ne 0) { throw "Sprite-palette lint failed" }

    New-Item -ItemType Directory -Force -Path $buildDirectory | Out-Null
    $exportArguments = @(
        "--headless",
        "--path", ('"{0}"' -f $projectRoot),
        "--export-release", '"Windows Offline Playtest"', ('"{0}"' -f $buildExecutable),
        "--log-file", ('"{0}"' -f $exportLog)
    )
    $exportProcess = Start-Process -FilePath $GodotExecutable -ArgumentList $exportArguments -Wait -PassThru -WindowStyle Hidden
    if ($exportProcess.ExitCode -ne 0 -or -not (Test-Path -LiteralPath $buildExecutable -PathType Leaf)) {
        throw "Windows release export failed"
    }

    $playtestProcess = Start-Process -FilePath $buildExecutable -ArgumentList "--headless" -PassThru -WindowStyle Hidden
    Start-Sleep -Seconds 3
    $playtestProcess.Refresh()
    if ($playtestProcess.HasExited) {
        throw "Exported build exited early with code $($playtestProcess.ExitCode)"
    }
    Stop-Process -Id $playtestProcess.Id -Force
    if (-not $playtestProcess.WaitForExit(5000)) {
        throw "Exported build process did not close within five seconds"
    }
    $playtestProcess = $null

    $buildFile = Get-Item -LiteralPath $buildExecutable
    $checksum = Get-FileHash -Algorithm SHA256 -LiteralPath $buildExecutable
    Write-Output "PASS: 66 gameplay/session checks, architecture lint, palette lint, export, and launch smoke."
    Write-Output "Build: $($buildFile.FullName)"
    Write-Output "Bytes: $($buildFile.Length)"
    Write-Output "SHA256: $($checksum.Hash)"
}
finally {
    if ($null -ne $playtestProcess) {
        $playtestProcess.Refresh()
        if (-not $playtestProcess.HasExited) {
            Stop-Process -Id $playtestProcess.Id -Force
            $null = $playtestProcess.WaitForExit(5000)
        }
    }
    Pop-Location
}
