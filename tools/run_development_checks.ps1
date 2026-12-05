param(
    [Parameter(Mandatory = $true)][string]$GodotExecutable,
    [Parameter(Mandatory = $true)][string]$PythonExecutable,
    [switch]$SkipBuild
)

$ErrorActionPreference = 'Stop'
$projectRoot = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).Path
$GodotExecutable = (Resolve-Path -LiteralPath $GodotExecutable).Path
$PythonExecutable = (Resolve-Path -LiteralPath $PythonExecutable).Path
$stageResults = [System.Collections.Generic.List[object]]::new()
. (Join-Path $PSScriptRoot 'release_fingerprint.ps1')
$sourceFingerprint = Get-ReleaseSourceFingerprint $projectRoot
$manifestPath = Join-Path $projectRoot 'outputs\development-qa\verification_manifest.json'
New-Item -ItemType Directory -Force -Path (Split-Path $manifestPath) | Out-Null
@{status='running'; buildVerified=$false; sourceFingerprint=$sourceFingerprint; startedUtc=[DateTime]::UtcNow.ToString('o')} |
    ConvertTo-Json | Set-Content -LiteralPath $manifestPath -Encoding utf8

function Invoke-QaStage([string]$Name, [string]$Scene, [string]$Marker, [bool]$Graphics = $false, [bool]$Record = $false) {
    $log = Join-Path $projectRoot ".godot\development-$Name.log"
    $arguments = @('--path', ('"{0}"' -f $projectRoot), '--scene', $Scene,
        '--audio-driver', 'Dummy', '--log-file', ('"{0}"' -f $log), '--quit-after', '7200')
    if ($Graphics) { $arguments += @('--rendering-method', 'gl_compatibility', '--resolution', '1152x864', '--max-fps', '60') }
    else { $arguments += '--headless' }
    if ($Record) { $arguments += @('--', '--record-qa') }
    $process = Start-Process -FilePath $GodotExecutable -ArgumentList $arguments -WorkingDirectory $projectRoot -WindowStyle Hidden -PassThru
    try {
        if (-not $process.WaitForExit(180000)) { throw "QA stage timed out: $Name" }
        $output = Get-Content -LiteralPath $log -Raw
        if ($process.ExitCode -ne 0 -or $output -match 'SCRIPT ERROR|(?m)^ERROR:' -or $output -notmatch [regex]::Escape($Marker)) {
            throw "QA stage failed: $Name; inspect $log"
        }
        $stageResults.Add(@{stage=$Name; status='passed'; log=$log})
        Write-Output "PASS: $Name"
    }
    finally {
        $process.Refresh()
        if (-not $process.HasExited) { Stop-Process -Id $process.Id -Force; $null = $process.WaitForExit(5000) }
        $process.Dispose()
    }
}

function Invoke-ExportSmoke([string]$BinaryPath, [string]$Name, [string[]]$UserArguments, [string]$Marker) {
    $log = Join-Path $projectRoot ".godot\development-exported-$Name.log"
    $arguments = @('--audio-driver', 'Dummy', '--max-fps', '60', '--quit-after', '120',
        '--log-file', ('"{0}"' -f $log), '--') + $UserArguments
    $process = Start-Process -FilePath $BinaryPath -ArgumentList $arguments -WindowStyle Hidden -PassThru
    try {
        if (-not $process.WaitForExit(15000)) { throw "Exported smoke timed out: $Name" }
        $output = Get-Content -LiteralPath $log -Raw
        if ($process.ExitCode -ne 0 -or $output -match 'SCRIPT ERROR|(?m)^ERROR:' -or $output -notmatch [regex]::Escape($Marker)) {
            throw "Exported smoke failed: $Name; inspect $log"
        }
        Write-Output "PASS: exported-$Name"
    }
    finally {
        $process.Refresh()
        if (-not $process.HasExited) { Stop-Process -Id $process.Id -Force; $null = $process.WaitForExit(5000) }
        $process.Dispose()
    }
}

Push-Location $projectRoot
try {
    if (-not $SkipBuild) {
        & (Join-Path $PSScriptRoot 'run_offline_release_checks.ps1') -GodotExecutable $GodotExecutable -PythonExecutable $PythonExecutable
    }
    else {
        Invoke-QaStage 'headless' 'res://tests/desync/test_runner.tscn' 'ALL HEADLESS TESTS PASSED'
    }
    Invoke-QaStage 'input-matrix' 'res://tests/qa/development_runner.tscn' 'DEVELOPMENT QA COMPLETE:'
    Invoke-QaStage 'cpu-measurements' 'res://tests/qa/performance_runner.tscn' 'CPU MEASUREMENTS COMPLETE:'
    Invoke-QaStage 'endurance' 'res://tests/qa/endurance_runner.tscn' 'ENDURANCE COMPLETE:'
    # Sequential runs avoid contaminating graphics timings with background QA.
    Invoke-QaStage 'session' 'res://tests/qa/session_runner.tscn' 'SESSION QA COMPLETE:' $true $true
    Invoke-QaStage 'training-controls' 'res://tests/qa/training_controls_runner.tscn' 'TRAINING CONTROLS QA COMPLETE:' $true
    Invoke-QaStage 'clean-quit' 'res://tests/qa/quit_runner.tscn' 'TITLE QUIT QA PASSED' $true
    Invoke-QaStage 'sprite-render' 'res://tests/qa/render_runner.tscn' 'RENDER COMPLETE:' $true
    Invoke-QaStage 'stage-coverage' 'res://tests/qa/stage_runner.tscn' 'STAGE COVERAGE COMPLETE:' $true
    Invoke-QaStage 'review-ui' 'res://tests/qa/animation_review_runner.tscn' 'ANIMATION REVIEW QA:' $true
    Invoke-QaStage 'replay-viewer' 'res://tests/qa/replay_viewer_runner.tscn' 'REPLAY VIEWER QA COMPLETE:' $true
    $manifest = @{status='passed'; createdUtc=[DateTime]::UtcNow.ToString('o'); buildVerified=(-not $SkipBuild); stages=$stageResults.ToArray(); sourceFingerprint=$sourceFingerprint}
    if (-not $SkipBuild) {
        $binary = Get-Item -LiteralPath (Join-Path $projectRoot 'build\IndieFighter-Offline-Playtest.exe')
        Invoke-ExportSmoke $binary.FullName 'review' @('--animation-review', '--record-qa') 'ANIMATION REVIEW READY'
        $replayFixture = Join-Path $projectRoot 'outputs\replay-viewer\sample_10_0_true.ifr'
        Invoke-ExportSmoke $binary.FullName 'replay' @('--replay-viewer', '--replay-file', ('"{0}"' -f $replayFixture)) 'REPLAY VIEWER VERIFIED: 110 frames'
        Invoke-ExportSmoke $binary.FullName 'controls' @('--controls') 'CONTROLS READY'
        $manifest.exportedGraphicalSmoke = 'passed'
        $manifest.exportedReplaySmoke = 'passed'
        $manifest.exportedControlsSmoke = 'passed'
        $manifest.build = @{path=$binary.FullName; bytes=$binary.Length; version=$binary.VersionInfo.ProductVersion;
            sha256=(Get-FileHash -LiteralPath $binary.FullName -Algorithm SHA256).Hash}
    }
    if ((Get-ReleaseSourceFingerprint $projectRoot) -ne $sourceFingerprint) {
        throw 'Source/assets changed during the release gate. Re-run against a stable workspace before using the build.'
    }
    $manifest | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath $manifestPath -Encoding utf8
    Write-Output 'DEVELOPMENT GATE PASSED'
}
catch {
    @{status='failed'; buildVerified=$false; error=$_.Exception.Message; createdUtc=[DateTime]::UtcNow.ToString('o'); stages=$stageResults.ToArray()} |
        ConvertTo-Json -Depth 8 | Set-Content -LiteralPath $manifestPath -Encoding utf8
    throw
}
finally { Pop-Location }
