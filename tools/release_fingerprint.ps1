function Get-ReleaseSourceFingerprint([string]$ProjectRoot) {
    $extensions = @('.gd', '.tscn', '.tres', '.cfg', '.py', '.ps1', '.png', '.svg', '.mp3', '.wav', '.ogg', '.import')
    $files = foreach ($folder in @('scripts', 'scenes', 'assets', 'tests', 'tools')) {
        Get-ChildItem -LiteralPath (Join-Path $ProjectRoot $folder) -Recurse -File |
            Where-Object { $_.Extension -in $extensions }
    }
    $files += Get-Item -LiteralPath (Join-Path $ProjectRoot 'project.godot'), (Join-Path $ProjectRoot 'export_presets.cfg')
    $lines = foreach ($file in ($files | Sort-Object FullName)) {
        $relative = $file.FullName.Substring($ProjectRoot.Length + 1).Replace('\', '/')
        '{0} {1}' -f (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash, $relative
    }
    $bytes = [System.Text.Encoding]::UTF8.GetBytes(($lines -join [System.Environment]::NewLine))
    $algorithm = [System.Security.Cryptography.SHA256]::Create()
    try { [System.BitConverter]::ToString($algorithm.ComputeHash($bytes)).Replace('-', '') }
    finally { $algorithm.Dispose() }
}
