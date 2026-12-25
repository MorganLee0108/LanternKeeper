# usage: .\tests\run.ps1 "--test-maps" [-Headless] [-Lines 80]
# 오류는 따로 받아 끝에 모아 보여 준다. (예전 방식은 SCRIPT ERROR 를 조용히 버렸다)
param([Parameter(Position=0)][string]$Args1,[switch]$Headless,[int]$Lines=80,[int]$Sec=280)
$g="$HOME\Tools\godot\Godot_v4.8-stable_win64_console.exe"; $p=Split-Path $PSScriptRoot
$a=@('--audio-driver','Dummy'); if($Headless){$a+='--headless'}
$a+=@('--path',"`"$p`"",'--')+($Args1 -split ' ')
$o=[IO.Path]::GetTempFileName(); $e=[IO.Path]::GetTempFileName()
$pr=Start-Process $g -ArgumentList $a -RedirectStandardOutput $o -RedirectStandardError $e -PassThru -WindowStyle Hidden
if(-not $pr.WaitForExit($Sec*1000)){ Stop-Process $pr.Id -Force; "FAIL 시간 초과 ($Sec 초)" }
Get-Content $o -Encoding utf8 | Where-Object { $_ -notmatch '^\s*$' } | Select-Object -First $Lines
$err=@(Get-Content $e -Encoding utf8 | Select-String 'SCRIPT ERROR|Parse Error|USER ERROR' -Context 0,1)
"SCRIPT ERRORS: $($err.Count)"
$err | Select-Object -First 12 | ForEach-Object { "  $($_.Line.Trim()) | $("$($_.Context.PostContext)".Trim())" }
Remove-Item $o,$e -ErrorAction SilentlyContinue
