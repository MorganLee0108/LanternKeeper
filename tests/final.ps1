# 빠른 최종 검증: 체크포인트에서 시작하는 구간들을 동시에 플레이하고 이음새를 확인한다. 항상 무음.
#   .\tests\final.ps1            구간 동시 플레이 + 회귀 테스트 + 무작위 연타 + 배포용 엔진 시험
#   .\tests\final.ps1 -Record    처음부터 한 번에 플레이하며 체크포인트를 새로 기록
param([switch]$Record,[int]$Jobs=0,[int]$Segments=0,[string]$Shots="",[switch]$NoRegress)
$ErrorActionPreference='Stop'
[Console]::OutputEncoding=[Text.Encoding]::UTF8
$g="$HOME\Tools\godot\Godot_v4.8-stable_win64_console.exe"; $p=Split-Path $PSScriptRoot; $ck="$PSScriptRoot\ckpt"
$tmp=Join-Path $env:TEMP "lk_final"; New-Item -ItemType Directory -Force $tmp | Out-Null
if(-not $Jobs){ $Jobs=[Math]::Max(2,[Environment]::ProcessorCount) }
if(-not $Segments){ $Segments=$Jobs*2 }
$base=@('--audio-driver','Dummy','--path',"`"$p`"",'--fixed-fps','60','--disable-vsync'); if(-not $Shots){ $base+='--headless' }
$sw=[Diagnostics.Stopwatch]::StartNew()
function Start-Run($name,$a,$ps){
  if($ps){ $exe='powershell.exe'; $al=@('-NoProfile','-ExecutionPolicy','Bypass','-File',"`"$ps`"")+$a } else { $exe=$g; $al=$base+@('--')+$a }
  $pr=Start-Process $exe -ArgumentList $al -RedirectStandardOutput "$tmp\$name.txt" -RedirectStandardError "$tmp\$name.err" -PassThru -WindowStyle Hidden
  $null=$pr.Handle
  [pscustomobject]@{name=$name;p=$pr;t0=$sw.Elapsed.TotalSeconds;sec=0}
}
# 대기열을 동시에 최대 $Jobs 개씩 처리
function Invoke-Queue($q){
  $run=@(); $fin=@(); $i=0
  while($i -lt $q.Count -or $run.Count){
    while($run.Count -lt $Jobs -and $i -lt $q.Count){ $run+=Start-Run $q[$i].name $q[$i].a $q[$i].ps; $i++ }
    Start-Sleep -Milliseconds 200
    $keep=@()
    foreach($r in $run){ $r.sec=[Math]::Round($sw.Elapsed.TotalSeconds-$r.t0,1)
      if($r.p.HasExited){ $fin+=$r } elseif($r.sec -gt 900){ taskkill /T /F /PID $r.p.Id | Out-Null; $fin+=$r } else { $keep+=$r } }
    $run=$keep
  }
  $fin
}
function Get-Result($name){
  $t=@(Get-Content "$tmp\$name.txt" -Encoding utf8); $e=@(Get-Content "$tmp\$name.err" -Encoding utf8 | Where-Object { $_ -match 'SCRIPT ERROR|missing texture' })
  [pscustomobject]@{ok=(($t -match '^DONE fails=0').Count -gt 0 -and $e.Count -eq 0);bad=(@($t -match '^FAIL')+$e | Select-Object -First 4);seam=($t -match '^SEAM' | Select-Object -First 1);end=(($t -match '^reached ending').Count -gt 0);losses=($t -match '^loss at').Count}
}
if($Record){
  if(Test-Path $ck){ Get-ChildItem $ck -Filter *.json | Remove-Item -Confirm:$false }
  $null=Invoke-Queue @(@{name='record';a=@('--test-play','record',"`"$ck`"")})
  $r=Get-Result 'record'; "기록: 엔딩 $($r.end)  정상 $($r.ok)  체크포인트 $((Get-ChildItem $ck -Filter *.json).Count)개  $([int]$sw.Elapsed.TotalSeconds)초"; $r.bad
  if($r.ok -and $r.end){ exit 0 } else { exit 1 }
}
$files=@(Get-ChildItem $ck -Filter *.json | Sort-Object Name)
if(-not $files.Count){ "체크포인트가 없습니다. 먼저 -Record 로 기록하세요."; exit 1 }
# 플레이 시간이 비슷하도록 구간을 나눈다
$fr=@($files | ForEach-Object { [long]([regex]::Match([IO.File]::ReadAllText($_.FullName),'"frames":(\d+)').Groups[1].Value) })
$total=$fr[-1]+20000; $starts=@(0)
for($k=1;$k -lt $fr.Count;$k++){ if($fr[$k]-$fr[$starts[-1]] -ge $total/$Segments){ $starts+=$k } }
$segs=for($k=0;$k -lt $starts.Count;$k++){ $to=if($k+1 -lt $starts.Count){$starts[$k+1]}else{-1}
  [pscustomobject]@{from=$starts[$k];to=$to;len=$(if($to -ge 0){$fr[$to]-$fr[$starts[$k]]}else{$total-$fr[$starts[$k]]});state="$ck\{0:00}.json" -f $starts[$k]} }
function Get-SegJob($x){ $a=@('--test-seg',$x.from,$x.to,"`"$($x.state)`"","`"$ck`"","`"$tmp\end$($x.from).json`""); if($Shots){$a+="`"$Shots\$('{0:00}' -f $x.from)`""}; @{name="seg$($x.from)";a=$a;len=$x.len} }
$q=@($segs | ForEach-Object { Get-SegJob $_ })
if($starts[0] -eq 0){ $q+=@{name='opening';len=1e9;a=@('--test-opening')} }
if(-not $NoRegress){ $n=0; foreach($a in @('--test-maps'),@('--test-resume'),@('--test-guide'),@('--test-ice'),@('--test-story'),@('--test-story','normal')){ $n++; $q+=@{name="reg$n$($a -join '')";a=$a;len=5000} } }
# 무작위 연타(난수 시작값, 저장, 프레임)와 배포용 엔진 시험. 같은 대기열에 넣어 동시에 도는 수가 $Jobs 를 넘지 않게 한다. 배포용은 한 자리만 쓰고 안에서도 하나씩 돌린다
if(-not $NoRegress -and -not $Shots){
  foreach($z in @(11,'08',12000),@(12,'24',12000),@(21,'50',12000),@(31,'61',12000),@(41,'64',30000)){ $q+=@{name="fuzz$($z[1])";a=@('--test-fuzz',$z[0],"`"$ck\$($z[1]).json`"",$z[2]);len=$z[2]/3} }
  $q+=@{name='release';ps="$PSScriptRoot\release.ps1";a=@('-Jobs','1');len=4000} }
$q=@($q | Sort-Object { -$_.len })      # 긴 것부터: 마지막에 하나만 남아 기다리는 일을 줄인다
$fin=Invoke-Queue $q
# 이음새가 다르면 실제로 끝난 상태에서 다음 구간을 다시 플레이한다
$redo=0
for($k=0;$k -lt $segs.Count-1;$k++){ $r=Get-Result "seg$($segs[$k].from)"
  if($r.ok -and $r.seam -match 'differs'){ "이음새 $($segs[$k].to) 다름 -> 다음 구간 재실행: $($r.seam)"; $segs[$k+1].state="$tmp\end$($segs[$k].from).json"; $null=Invoke-Queue @(Get-SegJob $segs[$k+1]); $redo++ } }
$bad=0; $loss=0
foreach($x in $q){ $r=Get-Result $x.name; $loss+=$r.losses; if(-not $r.ok){ $bad++; "실패 $($x.name)"; $r.bad } }
$end=(Get-Result "seg$($segs[-1].from)").end
$long=$fin | Sort-Object sec -Descending | Select-Object -First 3 | ForEach-Object { "$($_.name) $($_.sec)s" }
"결과: 실패 $bad  엔딩 $end  구간 $($segs.Count)  재실행 $redo  패배 후 재도전 $loss  총 $([int]$sw.Elapsed.TotalSeconds)초  (가장 긴 작업: $($long -join ', '))"
if($bad -or -not $end){ exit 1 }