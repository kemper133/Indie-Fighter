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
$parkedModules = $null

if (-not (Test-Path -LiteralPath $GodotExecutable -PathType Leaf)) {
    throw "Godot executable not found: $GodotExecutable"
}
if (-not (Test-Path -LiteralPath $PythonExecutable -PathType Leaf)) {
    throw "Python executable not found: $PythonExecutable"
}

Push-Location $projectRoot
try {
    # The spreadsheet helper can use a junction to bundled Node dependencies.
    # Park only that junction beneath Godot's ignored cache while importing;
    # never traverse or modify its external target. Restore it even on failure.
    $modulesPath = Join-Path $projectRoot "node_modules"
    if (Test-Path -LiteralPath $modulesPath) {
        $modules = Get-Item -LiteralPath $modulesPath
        if ($modules.LinkType -eq "Junction") {
            $parkingPath = Join-Path $projectRoot ".godot\release-node-modules"
            if (Test-Path -LiteralPath $parkingPath) { throw "Module parking path already exists: $parkingPath" }
            if ($modules.FullName -ne $modulesPath -or -not $parkingPath.StartsWith($projectRoot + "\")) {
                throw "Module parking paths escaped project"
            }
            New-Item -ItemType Directory -Force -Path (Join-Path $projectRoot ".godot") | Out-Null
            Move-Item -LiteralPath $modulesPath -Destination $parkingPath
            $parkedModules = $parkingPath
        }
    }

    & $PythonExecutable "tools/build_stable_strike_atlases.py" --check
    if ($LASTEXITCODE -ne 0) { throw "Stable strike atlas regeneration check failed" }
    & $PythonExecutable "tools/test_sprite_importers.py"
    if ($LASTEXITCODE -ne 0) { throw "Sprite importer unit tests failed" }
    & $PythonExecutable "tools/lint_runtime_assets.py"
    if ($LASTEXITCODE -ne 0) { throw "Runtime atlas/import contract failed" }
    & $PythonExecutable "tools/build_reference_character_runtime_atlas.py" "assets/characters/nathan_black_cps1_atlas.png" "assets/characters/nathan_black_flatliner_cps1_atlas.png" "assets/characters/nathan_black_runtime_atlas.png" --secondary-special "assets/characters/nathan_black_microphone_special_cps1_atlas.png" --taunt "assets/characters/nathan_black_taunt_cps1_atlas.png" --frame-width 160 --frame-height 112 --reference-height 95 --check
    if ($LASTEXITCODE -ne 0) { throw "Nathan atlas regeneration check failed" }
    & $PythonExecutable "tools/build_reference_character_runtime_atlas.py" "assets/characters/red_outfit_fighter_cps1_atlas.png" "assets/characters/kemper_chokeslam_cps1_atlas.png" "assets/characters/kemper_runtime_atlas.png" --secondary-special "assets/characters/red_outfit_chain_special_cps1_atlas.png" --frame-width 160 --frame-height 112 --reference-height 95 --check
    if ($LASTEXITCODE -ne 0) { throw "Kemper atlas regeneration check failed" }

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
    if ((Get-Content -LiteralPath $importLog -Raw) -match 'SCRIPT ERROR|(?m)^ERROR:') {
        throw "Godot import reported errors despite its exit status"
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
    & $PythonExecutable "tools/lint_sprite_palette.py" "assets/characters/big_monster_stable_atlas.png" "assets/characters/luchador_stable_atlas.png"
    if ($LASTEXITCODE -ne 0) { throw "Stable strike palette lint failed" }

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
    if ((Get-Content -LiteralPath $exportLog -Raw) -match 'SCRIPT ERROR|(?m)^ERROR:') {
        throw "Godot export reported errors despite its exit status"
    }

    $smokeLog = Join-Path $projectRoot '.godot\release-headless-smoke.log'
    $playtestProcess = Start-Process -FilePath $buildExecutable -ArgumentList @('--headless', '--log-file', ('"{0}"' -f $smokeLog)) -PassThru -WindowStyle Hidden
    Start-Sleep -Seconds 3
    $playtestProcess.Refresh()
    if ($playtestProcess.HasExited) {
        throw "Exported build exited early with code $($playtestProcess.ExitCode)"
    }
    if ((Get-Content -LiteralPath $smokeLog -Raw) -match 'SCRIPT ERROR|(?m)^ERROR:') {
        throw 'Exported startup reported an error'
    }
    Stop-Process -Id $playtestProcess.Id -Force
    if (-not $playtestProcess.WaitForExit(5000)) {
        throw "Exported build process did not close within five seconds"
    }
    $playtestProcess = $null

    $buildFile = Get-Item -LiteralPath $buildExecutable
    $checksum = Get-FileHash -Algorithm SHA256 -LiteralPath $buildExecutable
    $testCount = ([regex]::Matches($testOutput, '(?m)^test_.*: PASS')).Count
    Write-Output "PASS: $testCount gameplay/session checks, strike source verification, architecture lint, palette lint, export, and launch smoke."
    Write-Output "Build: $($buildFile.FullName)"
    Write-Output "Bytes: $($buildFile.Length)"
    Write-Output "SHA256: $($checksum.Hash)"
}
finally {
    if ($null -ne $parkedModules) {
        Move-Item -LiteralPath $parkedModules -Destination (Join-Path $projectRoot "node_modules")
    }
    if ($null -ne $playtestProcess) {
        $playtestProcess.Refresh()
        if (-not $playtestProcess.HasExited) {
            Stop-Process -Id $playtestProcess.Id -Force
            $null = $playtestProcess.WaitForExit(5000)
        }
    }
    Pop-Location
}
