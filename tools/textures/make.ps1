# Rebuilds Media/*.tga (the ledger look) from the pictures in art/.
# Needs LuaJIT on PATH (or in $env:LUAJIT). Run from the repository root:
#   powershell -ExecutionPolicy Bypass -File tools/textures/make.ps1
$ErrorActionPreference = "Stop"
$root = Get-Location
$here = Join-Path $root "tools\textures"
$tmp = Join-Path ([System.IO.Path]::GetTempPath()) "enemytracker-textures"
New-Item -ItemType Directory -Force $tmp | Out-Null
$sources = @{ "mock" = "art\mockup.png"; "emblems" = "art\portraits.png"; "leather" = "art\leather.jpg";
              "parch" = "art\parchment.jpg"; "seal" = "art\seal.jpg";
              "classes" = "art\classes.png" }
foreach ($k in $sources.Keys) { & (Join-Path $here "dump.ps1") (Join-Path $root $sources[$k]) (Join-Path $tmp "$k.raw") }
$luajit = if ($env:LUAJIT) { $env:LUAJIT } else { "luajit" }
& $luajit (Join-Path $here "build.lua") $tmp (Join-Path $root "Media")
& (Join-Path $here "topng.ps1") (Join-Path $tmp "avatar.raw") (Join-Path $root "docs\curseforge\avatar.png")
Remove-Item -Recurse -Force $tmp
