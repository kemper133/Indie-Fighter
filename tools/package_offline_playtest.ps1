param([string]$OutputDirectory = '')
$ErrorActionPreference = 'Stop'
$projectRoot = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).Path
. (Join-Path $PSScriptRoot 'release_fingerprint.ps1')
$manifestPath = Join-Path $projectRoot 'outputs\development-qa\verification_manifest.json'
$manifest = Get-Content -LiteralPath $manifestPath -Raw | ConvertFrom-Json
$binary = Get-Item -LiteralPath (Join-Path $projectRoot 'build\IndieFighter-Offline-Playtest.exe')
$hash = (Get-FileHash -LiteralPath $binary.FullName -Algorithm SHA256).Hash
if ($manifest.status -ne 'passed' -or -not $manifest.buildVerified -or $manifest.build.sha256 -ne $hash -or
    $manifest.exportedControlsSmoke -ne 'passed' -or $manifest.sourceFingerprint -ne (Get-ReleaseSourceFingerprint $projectRoot)) {
    throw 'The current source and executable do not have a complete matching release gate. Run run_development_checks.ps1 first.'
}
if ([string]::IsNullOrWhiteSpace($OutputDirectory)) { $OutputDirectory = Join-Path $projectRoot 'build\packages' }
$OutputDirectory = [System.IO.Path]::GetFullPath($OutputDirectory)
New-Item -ItemType Directory -Force -Path $OutputDirectory | Out-Null
$name = 'IndieFighter-{0}-{1}.zip' -f $manifest.build.version, $hash.Substring(0, 12)
$destination = Join-Path $OutputDirectory $name
if (Test-Path -LiteralPath $destination) { throw "Package already exists; preserved without overwrite: $destination" }
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem
$archive = [System.IO.Compression.ZipFile]::Open($destination, [System.IO.Compression.ZipArchiveMode]::Create)
try {
    $files = @($binary.FullName, (Join-Path $projectRoot 'OFFLINE_QUICKSTART.md'), (Join-Path $projectRoot 'TRAINING_AND_CONTROLS.md'))
    foreach ($file in $files) {
        $null = [System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive, $file, [System.IO.Path]::GetFileName($file), [System.IO.Compression.CompressionLevel]::Optimal)
    }
    $entry = $archive.CreateEntry('RELEASE_INFO.json')
    $writer = [System.IO.StreamWriter]::new($entry.Open(), [System.Text.UTF8Encoding]::new($false))
    try {
        $writer.Write((@{version=$manifest.build.version; executable=$binary.Name; executableSha256=$hash;
            sourceFingerprint=$manifest.sourceFingerprint; verifiedUtc=$manifest.createdUtc; manualAcceptance='pending'} | ConvertTo-Json))
    }
    finally { $writer.Dispose() }
}
finally { $archive.Dispose() }
# Verify the compressed executable by streaming it back; do not extract/launch
# arbitrary archive paths and do not include user settings, captures or notes.
$archive = [System.IO.Compression.ZipFile]::OpenRead($destination)
try {
    if ($archive.Entries.Count -ne 4) { throw 'Unexpected package contents' }
    $entry = $archive.GetEntry($binary.Name)
    $stream = $entry.Open()
    $algorithm = [System.Security.Cryptography.SHA256]::Create()
    try { $packedHash = [System.BitConverter]::ToString($algorithm.ComputeHash($stream)).Replace('-', '') }
    finally { $stream.Dispose(); $algorithm.Dispose() }
    if ($packedHash -ne $hash) { throw 'Compressed executable checksum mismatch; do not use this package' }
}
finally { $archive.Dispose() }
Write-Output "PACKAGE VERIFIED: $destination"
Write-Output "ZIP SHA256: $((Get-FileHash -LiteralPath $destination -Algorithm SHA256).Hash)"
