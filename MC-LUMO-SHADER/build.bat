<# :
@echo off
rem Double-clic : fabrique le zip du shader dans le dossier build (rien a compiler, Minecraft le fait au lancement)
setlocal
set "FICHIER=%~f0"
powershell -NoProfile -ExecutionPolicy Bypass -Command "& ([scriptblock]::Create((Get-Content -LiteralPath $env:FICHIER -Raw)))"
pause
exit /b
#>
$ErrorActionPreference = 'Stop'
$ici = Split-Path -Parent $env:FICHIER
$src = Join-Path $ici 'shaders'
$ver = '0'
if ((Get-Content (Join-Path $ici 'tools\build.py') -Raw) -match "VER='([^']+)'") { $ver = $Matches[1] }
$s = [string][char]0xA7
$nom = "${s}b${s}lMC${s}d${s}  LUMO ${s}e${s}lSHADERS ${s}r${s}7v$ver"
$out = Join-Path $ici 'build'
New-Item -ItemType Directory -Force $out | Out-Null
$zip = Join-Path $out "$nom.zip"; $n = 2
while (Test-Path -LiteralPath $zip) { $zip = Join-Path $out "$nom ($n).zip"; $n++ }
Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
$z = [IO.Compression.ZipFile]::Open($zip, 'Create')
try {
    # OptiFine a besoin d'une entree par dossier
    [void]$z.CreateEntry('shaders/')
    Get-ChildItem -LiteralPath $src -Recurse -Directory | Sort-Object FullName | ForEach-Object {
        [void]$z.CreateEntry('shaders/' + $_.FullName.Substring($src.Length + 1).Replace('\', '/') + '/')
    }
    $c = 0
    Get-ChildItem -LiteralPath $src -Recurse -File | Sort-Object FullName | ForEach-Object {
        $a = 'shaders/' + $_.FullName.Substring($src.Length + 1).Replace('\', '/')
        [void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile($z, $_.FullName, $a, 'Optimal'); $c++
    }
} finally { $z.Dispose() }
Write-Host "OK : $c fichiers, version $ver"
Write-Host $zip
