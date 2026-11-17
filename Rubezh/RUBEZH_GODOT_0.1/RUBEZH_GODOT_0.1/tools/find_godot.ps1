$ErrorActionPreference = 'SilentlyContinue'
$roots = @(
    $PSScriptRoot + '\..',
    "$env:USERPROFILE\Downloads",
    "$env:USERPROFILE\Desktop",
    "$env:USERPROFILE\Documents"
)
$candidates = @()
foreach ($root in $roots) {
    if (Test-Path $root) {
        $candidates += Get-ChildItem -Path $root -Filter 'Godot*.exe' -File -ErrorAction SilentlyContinue
    }
}
$cmd = Get-Command godot -ErrorAction SilentlyContinue
if ($cmd) {
    $candidates += Get-Item $cmd.Source
}
$chosen = $candidates | Sort-Object LastWriteTime -Descending | Select-Object -First 1
if ($chosen) { Write-Output $chosen.FullName }
