# Maintainer build only. Requires Windows x64, Zig 0.13.0 and the SDK header
# from revision 331c34c436040ece900668ce9da5e3d89cd6210f (sdk/include/vise.h).
param(
    [Parameter(Mandatory)][string]$Sdk,
    [string]$Zig = 'zig',
    [string]$Output = (Join-Path $PSScriptRoot 'VCPRESENCE-0.2.1-win64.zip')
)
$ErrorActionPreference = 'Stop'
$header = Join-Path $Sdk 'vise.h'
if ((Get-FileHash $header).Hash -ne 'D19F491571F5495EBACB2284E8947F0008629CFE001479E794F94F2C0B365D24') {
    throw 'Expected the original 0.9.10 SDK header with LF endings'
}
if ((& $Zig version) -ne '0.13.0') { throw 'Use Zig 0.13.0' }
if (Test-Path -LiteralPath $Output) { throw 'Choose a new ZIP path' }
$temp = Join-Path ([IO.Path]::GetTempPath()) ('vcp-' + [guid]::NewGuid())
$outDir = New-Item -ItemType Directory -Path $temp
$temp = Join-Path $outDir.FullName 'package'
$plugins = New-Item -ItemType Directory -Path (Join-Path $temp 'plugins') -Force
$scripts = New-Item -ItemType Directory -Path (Join-Path $temp 'scripts')
$plugin = Join-Path $outDir.FullName 'vcpresence.asi'
& $Zig cc -O2 -g0 -shared -I $Sdk (Join-Path $PSScriptRoot 'vcpresence.c') -o $plugin
if ($LASTEXITCODE) { throw 'Compilation failed' }
$binary = [Text.Encoding]::ASCII.GetString([IO.File]::ReadAllBytes($plugin))
if ($binary -match 'vcpresence-test|Users\\' -or $binary -notmatch 'vise_plugin_init') {
    throw 'Unexpected plugin contents'
}
Copy-Item $plugin $plugins.FullName
Copy-Item (Join-Path $PSScriptRoot 'vcpresence.luau') $scripts.FullName
Copy-Item (Join-Path $PSScriptRoot 'THIRD-PARTY-NOTICES.txt') (Join-Path $temp 'VCPRESENCE-NOTICES.txt')
if (@(Get-ChildItem $temp -File -Recurse).Count -ne 3) { throw 'Unexpected package files' }
Add-Type -AssemblyName System.IO.Compression.FileSystem
[IO.Compression.ZipFile]::CreateFromDirectory($temp, $Output)
Get-FileHash $Output | Select-Object Hash, Path
