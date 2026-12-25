param($what,$dir,$sec=100)
$p=Split-Path (Split-Path $PSScriptRoot); $g="$HOME\Tools\godot\Godot_v4.8-stable_win64_console.exe"
$pr=Start-Process $g -ArgumentList @('--audio-driver','Dummy','--path',$p,'--','--test-tour',$dir,$what) -RedirectStandardOutput "$env:TEMP\t.txt" -RedirectStandardError "$env:TEMP\te.txt" -PassThru -WindowStyle Hidden
if(-not $pr.WaitForExit($sec*1000)){Stop-Process $pr.Id -Force; "KILLED"}
Get-Content "$env:TEMP\t.txt" -Encoding utf8 -Tail 6; Get-Content "$env:TEMP\te.txt" -Encoding utf8 -TotalCount 14
