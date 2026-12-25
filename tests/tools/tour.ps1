param($what,$dir,$sec=100)
$p=Split-Path (Split-Path $PSScriptRoot); $g="$HOME\Tools\godot\Godot_v4.8-stable_win64_console.exe"
# 실제 저장 폴더를 쓰지 않는다
$old=$env:APPDATA; $env:APPDATA="$env:TEMP\lk_tour"; New-Item -ItemType Directory -Force $env:APPDATA | Out-Null
$pr=Start-Process $g -ArgumentList @('--audio-driver','Dummy','--path',$p,'--','--test-tour',$dir,$what) -RedirectStandardOutput "$env:TEMP\t.txt" -RedirectStandardError "$env:TEMP\te.txt" -PassThru -WindowStyle Hidden
if(-not $pr.WaitForExit($sec*1000)){Stop-Process $pr.Id -Force; "KILLED"}
$env:APPDATA=$old
Get-Content "$env:TEMP\t.txt" -Encoding utf8 -Tail 6; Get-Content "$env:TEMP\te.txt" -Encoding utf8 -TotalCount 14
