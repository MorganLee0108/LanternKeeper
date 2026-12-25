param($exe,$app,$dir,$keys)
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;using System.Runtime.InteropServices;
public class W{[DllImport("user32.dll")]public static extern bool PostMessage(IntPtr h,uint m,IntPtr w,IntPtr l);
[DllImport("user32.dll")]public static extern bool PrintWindow(IntPtr h,IntPtr d,uint f);
[DllImport("user32.dll")]public static extern uint MapVirtualKey(uint c,uint t);
[DllImport("user32.dll")]public static extern bool GetClientRect(IntPtr h,out R r);public struct R{public int l,t,r,b;}}
"@
$env:APPDATA=$app; New-Item -ItemType Directory -Force $dir | Out-Null
$pr=Start-Process $exe -ArgumentList '--audio-driver','Dummy','--windowed','--resolution','960x540' -PassThru
$null=$pr.Handle; Start-Sleep 7; $pr.Refresh(); $h=$pr.MainWindowHandle
$vk=@{Z=0x5A;X=0x58;D=0x28;U=0x26;L=0x25;R=0x27}; $n=0
function Send-Key($k){ $v=$vk[$k]; $sc=[W]::MapVirtualKey($v,0); $e=0; if($k -in 'D','U','L','R'){$e=0x1000000}
 [void][W]::PostMessage($h,0x100,[IntPtr]$v,[IntPtr][int64](1+($sc*65536)+$e)); Start-Sleep -Milliseconds 90; [void][W]::PostMessage($h,0x101,[IntPtr]$v,[IntPtr][int64](3221225473+($sc*65536)+$e)); Start-Sleep -Milliseconds 350 }
function Test-Dark { $b=New-Object Drawing.Bitmap 960,540; $g=[Drawing.Graphics]::FromImage($b); $d=$g.GetHdc(); [void][W]::PrintWindow($h,$d,3); $g.ReleaseHdc($d); $m=0; for($x=40;$x -lt 920;$x+=40){ foreach($y in 30,60,100,440,480,520){ $m=[Math]::Max($m,$b.GetPixel($x,$y).GetBrightness()) } }; $g.Dispose(); $b.Dispose(); $m -lt 0.2 }
foreach($k in $keys.Split(' ')){ if($k -eq 'G'){ $t0=Get-Date; while(((Get-Date)-$t0).TotalSeconds -lt 60){ if(Test-Dark){ Start-Sleep -Milliseconds 900; if(Test-Dark){ 'over at {0:0}s' -f ((Get-Date)-$t0).TotalSeconds; break } }; Send-Key 'Z' } } elseif($k -eq 'S'){ $n++; $r=New-Object W+R; [void][W]::GetClientRect($h,[ref]$r); $b=New-Object Drawing.Bitmap ([Math]::Max(1,$r.r)),([Math]::Max(1,$r.b)); $g=[Drawing.Graphics]::FromImage($b); $d=$g.GetHdc(); [void][W]::PrintWindow($h,$d,3); $g.ReleaseHdc($d); $b.Save(("$dir\{0:00}.png" -f $n)); $g.Dispose(); $b.Dispose() } elseif($k -match '^W(\d+)$'){ Start-Sleep -Milliseconds ([int]$Matches[1]) } elseif($k -match '^H([UDLR])(\d+)$'){ $v=$vk[$Matches[1]]; $ms=[int]$Matches[2]; $sc=[W]::MapVirtualKey($v,0); [void][W]::PostMessage($h,0x100,[IntPtr]$v,[IntPtr][int64](1+($sc*65536)+0x1000000)); Start-Sleep -Milliseconds $ms; [void][W]::PostMessage($h,0x101,[IntPtr]$v,[IntPtr][int64](3221225473+($sc*65536)+0x1000000)) } elseif(-not $pr.HasExited){ Send-Key $k } }
$null=$pr.Handle; "alive: $(-not $pr.HasExited) exit $(if($pr.HasExited){'0x{0:X8}' -f $pr.ExitCode})"; if(-not $pr.HasExited){ Stop-Process $pr.Id -Force }
