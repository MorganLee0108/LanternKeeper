# 배포용 엔진 시험: 개발용 엔진은 오류만 내고 이어 가지만 배포판은 튕기는 문제(v1.3.0 의 S12)를 잡는다.
#   .\tests\release.ps1          원본을 읽어 .pck 로 묶기(pack.gd) -> 배포용 엔진으로 다섯 가지 시험
#   .\tests\release.ps1 -Old     복사본만 v1.3.0 방식으로 되돌린다. credits 와 lose 가 실패해야 이 시험이 제대로 도는 것이다
#   .\tests\release.ps1 -Export  고도의 실제 내보내기로 묶는다. 1분쯤 걸린다. 배포 전에 한 번
#   .\tests\release.ps1 -Keep    임시 폴더를 남긴다
# 원본 폴더에는 아무것도 쓰지 않는다. 저장과 설정도 임시 폴더 안에서만 만든다.
param([switch]$Old,[switch]$Export,[switch]$Keep,[int]$Jobs=2,[int]$Sec=60)
$ErrorActionPreference='Stop'
[Console]::OutputEncoding=[Text.Encoding]::UTF8
$g="$HOME\Tools\godot\Godot_v4.8-stable_win64_console.exe"; $p=Split-Path $PSScriptRoot
$tpl="$env:APPDATA\Godot\export_templates\4.8.stable\windows_release_x86_64.exe"
if(-not (Test-Path $tpl)){ $tpl="$HOME\AppData\Roaming\Godot\export_templates\4.8.stable\windows_release_x86_64.exe" }
if(-not (Test-Path $tpl)){ "FAIL 배포용 엔진(export template)이 없습니다: $tpl"; "DONE fails=1"; exit 1 }
$sw=[Diagnostics.Stopwatch]::StartNew()
$tmp=Join-Path $env:TEMP ("lk_release_"+[Guid]::NewGuid().ToString('N').Substring(0,12))
New-Item -ItemType Directory $tmp | Out-Null
$copy="$tmp\src"; $out="$tmp\out"; New-Item -ItemType Directory $out,"$tmp\appdata" | Out-Null
$oldData=$env:APPDATA; $utf8=New-Object Text.UTF8Encoding $false
$fails=0
function Edit-Copy($file,$from,$to,$count){
  $s=[IO.File]::ReadAllText("$copy\$file"); $n=[regex]::Matches($s,[regex]::Escape($from)).Count
  if($n -ne $count){ throw "$file 에서 '$from' 을 $count 번 찾아야 하는데 $n 번입니다. release.ps1 을 새 코드에 맞춰 주세요." }
  [IO.File]::WriteAllText("$copy\$file",$s.Replace($from,$to),$utf8)
}
function Start-Hidden($exe,$a,$name){
  $pr=Start-Process $exe -ArgumentList $a -RedirectStandardOutput "$tmp\$name.txt" -RedirectStandardError "$tmp\$name.err" -PassThru -WindowStyle Hidden
  $null=$pr.Handle; $pr
}
try {
  if($Export){
    robocopy $p $copy /E /MT:4 /NFL /NDL /NJH /NJS /NP /XD "$p\.git" "$p\dist" "$p\docs" "$p\licenses" "$p\.claude" "$p\tests\ckpt" | Out-Null
    if($LASTEXITCODE -ge 8){ throw "복사 실패 (robocopy $LASTEXITCODE)" }
    # git 이 줄 끝을 바꾼 .import 는 그림을 모두 다시 가져오게 한다. 복사본에서 되돌린다
    foreach($f in [IO.Directory]::GetFiles("$copy\assets","*.import",[IO.SearchOption]::AllDirectories)){ $s=[IO.File]::ReadAllText($f); if(-not $s.Contains("`r")){ break }; $m=[IO.File]::GetLastWriteTimeUtc($f); [IO.File]::WriteAllText($f,$s.Replace("`r",""),$utf8); [IO.File]::SetLastWriteTimeUtc($f,$m) }
    Edit-Copy 'export_presets.cfg' 'exclude_filter="tests/*,' 'exclude_filter="' 1
    Edit-Copy 'export_presets.cfg' '[preset.0.options]' ("[preset.0.options]`n`ncustom_template/release=`""+$tpl.Replace('\','/')+'"') 1
  } else {      # 고칠 파일만 복사한다. 나머지는 pack.gd 가 원본에서 읽는다
    New-Item -ItemType Directory "$copy\scripts","$tmp\empty" | Out-Null
    Copy-Item "$p\scripts\main.gd" "$copy\scripts\main.gd"; [IO.File]::WriteAllText("$tmp\empty\project.godot","config_version=5`n",$utf8)
  }
  # 시험 진입만 연다. 그 밖의 게임 코드는 그대로다
  Edit-Copy 'scripts\main.gd' 'if OS.is_debug_build() and args.size() > 0' 'if args.size() > 0' 1
  if($Old){ Edit-Copy 'scripts\main.gd' "`tawait never" "`tawait get_tree().create_timer(99999).timeout" 2 }
  $env:APPDATA="$tmp\appdata"
  $a=if($Export){ @('--path',"`"$copy`"",'--export-release','"Windows"',"`"$out\lk.exe`"") } else { @('--path',"`"$tmp\empty`"",'--script',"`"$PSScriptRoot\pack.gd`"",'--',"`"$p`"","`"$copy`"","`"$out\lk.pck`"") }
  $pr=Start-Hidden $g (@('--headless','--audio-driver','Dummy')+$a) 'export'
  if(-not $pr.WaitForExit(300000)){ taskkill /T /F /PID $pr.Id | Out-Null; throw '묶기 시간 초과' }
  if($pr.ExitCode -ne 0 -or -not (Test-Path "$out\lk.pck")){ Get-Content "$tmp\export.txt","$tmp\export.err" -Encoding utf8 | Select-Object -Last 8; throw "묶기 실패 (종료 코드 $($pr.ExitCode))" }
  if(-not $Export){ Copy-Item $tpl "$out\lk.exe" }
  $built=[int]$sw.Elapsed.TotalSeconds
  $names=@{credits='크레딧 뒤 제목';lose='우두머리에게 지고 제목으로';menu='메뉴에서 제목으로';new='새 이야기 시작';continue='이어하기'}
  $q=@('credits','lose','menu','new','continue'); $run=@(); $i=0
  while($i -lt $q.Count -or $run.Count){
    while($run.Count -lt $Jobs -and $i -lt $q.Count){ $n=$q[$i]; $i++
      $a=@('--headless','--audio-driver','Dummy','--fixed-fps','60','--disable-vsync','--','--test-release',$n,"`"$p\tests\ckpt\22.json`"")
      $run+=[pscustomobject]@{n=$n;p=(Start-Hidden "$out\lk.exe" $a $n);t0=$sw.Elapsed.TotalSeconds;late=$false} }
    Start-Sleep -Milliseconds 150
    $keepRun=@()
    foreach($r in $run){
      if(-not $r.p.HasExited){
        if($sw.Elapsed.TotalSeconds-$r.t0 -lt $Sec){ $keepRun+=$r; continue }
        taskkill /T /F /PID $r.p.Id | Out-Null; $r.late=$true; $r.p.WaitForExit() }
      $o=@(Get-Content "$tmp\$($r.n).txt" -Encoding utf8); $e=@(Get-Content "$tmp\$($r.n).err" -Encoding utf8 | Where-Object { $_ -match 'SCRIPT ERROR|CrashHandler|is null' })
      $code=$r.p.ExitCode; $real=($o -match '^REL \w+ debug=false').Count -gt 0; $done=($o -match '^DONE fails=0').Count -gt 0 -and ($o -match '끝까지 확인').Count -gt 0
      $ok=$code -eq 0 -and $done -and $real -and $e.Count -eq 0 -and -not $r.late
      $why=if($r.late){"시간 초과 ($Sec 초)"}elseif($code -ne 0 -and -not ($o -match '^DONE')){'튕김 (종료 코드 0x{0:X8})' -f $code}elseif(-not $real){'배포용 엔진이 아님'}elseif(-not $done){'끝까지 확인하지 못함'}else{"종료 코드 $code"}
      if($ok){ "통과 $($r.n)  $($names[$r.n])  $([Math]::Round($sw.Elapsed.TotalSeconds-$r.t0,1))초" }
      else{ $fails++; "FAIL $($r.n)  $($names[$r.n]): $why"; @($o -match '^FAIL')+$e | Select-Object -First 4 | ForEach-Object { "  $_" } }
    }
    $run=$keepRun
  }
  "배포용 엔진 시험: 실패 $fails / $($q.Count)  묶기 ${built}초  총 $([int]$sw.Elapsed.TotalSeconds)초"
} catch { $fails++; "FAIL $($_.Exception.Message)" }
finally {
  $env:APPDATA=$oldData
  if($Keep){ "남긴 폴더: $tmp" }
  else{ for($k=0;$k -lt 5 -and (Test-Path $tmp);$k++){ try{ Remove-Item $tmp -Recurse -Force -Confirm:$false -ErrorAction Stop }catch{ Start-Sleep -Milliseconds 400 } } }
}
"DONE fails=$fails"
if($fails){ exit 1 } else { exit 0 }
