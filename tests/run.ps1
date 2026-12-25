# usage: .\tests\run.ps1 "--test-maps" [-Headless] [-Lines 80]
param([Parameter(Position=0)][string]$Args1,[switch]$Headless,[int]$Lines=80)
$g="$HOME\Tools\godot\Godot_v4.8-stable_win64_console.exe"; $p=Split-Path $PSScriptRoot
$a=@('--audio-driver','Dummy'); if($Headless){$a+='--headless'}
[Console]::OutputEncoding=[Text.Encoding]::UTF8
$ErrorActionPreference='SilentlyContinue'
$o=& $g @a --path $p -- ($Args1 -split ' ') 2>&1 | ForEach-Object { "$_" }
$o | Where-Object { $_ -notmatch '^\s*$|CategoryInfo|FullyQualified|^At line' } | Select-Object -First $Lines