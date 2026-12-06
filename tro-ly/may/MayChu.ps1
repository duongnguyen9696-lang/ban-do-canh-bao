# Tro ly giong noi CAPPL - may chu cuc bo (chi nghe tren localhost)
$ErrorActionPreference = 'Continue'
$dir  = Split-Path -Parent $MyInvocation.MyCommand.Path
$port = 8686
$goc  = "http://localhost:$port"

# Chi chay 1 ban
$mtx = New-Object System.Threading.Mutex($false, 'Local\TroLyGiongNoiCAPPL')
if (-not $mtx.WaitOne(0)) { exit }

# Ma bao ve: chi trang tro ly cua may moi gui lenh duoc
$tokFile = Join-Path $dir 'token.txt'
if (-not (Test-Path $tokFile)) { [guid]::NewGuid().ToString('N') | Set-Content -Path $tokFile -Encoding ASCII }
$token = (Get-Content $tokFile -Raw).Trim()

Add-Type -AssemblyName System.Windows.Forms, System.Drawing
$wsh = New-Object -ComObject WScript.Shell
$utf8 = New-Object System.Text.UTF8Encoding($false)
$nhatKy = Join-Path $dir 'nhatky.txt'

function Ghi([string]$s) {
  try { Add-Content -Path $nhatKy -Value ((Get-Date -Format 'dd/MM/yyyy HH:mm:ss') + '  ' + $s) -Encoding UTF8 } catch {}
}

function Tra($ctx, [int]$ma, [string]$kieu, [byte[]]$b) {
  $r = $ctx.Response
  $r.StatusCode = $ma
  $r.ContentType = $kieu
  $r.Headers.Add('Cache-Control', 'no-store')
  $r.ContentLength64 = $b.Length
  $r.OutputStream.Write($b, 0, $b.Length)
  $r.OutputStream.Close()
}
function TraJson($ctx, $obj, [int]$ma = 200) {
  Tra $ctx $ma 'application/json; charset=utf-8' ($utf8.GetBytes(($obj | ConvertTo-Json -Compress)))
}

function ChupManHinh {
  $thuMuc = Join-Path ([Environment]::GetFolderPath('MyPictures')) 'Chup man hinh - Tro ly'
  if (-not (Test-Path $thuMuc)) { New-Item -ItemType Directory -Path $thuMuc | Out-Null }
  $vung = [System.Windows.Forms.SystemInformation]::VirtualScreen
  $bmp = New-Object System.Drawing.Bitmap $vung.Width, $vung.Height
  $g = [System.Drawing.Graphics]::FromImage($bmp)
  $g.CopyFromScreen($vung.Left, $vung.Top, 0, 0, $bmp.Size)
  $tep = Join-Path $thuMuc ('Man hinh ' + (Get-Date -Format 'yyyy-MM-dd HH.mm.ss') + '.png')
  $bmp.Save($tep, [System.Drawing.Imaging.ImageFormat]::Png)
  $g.Dispose(); $bmp.Dispose()
  return $tep
}

function Gon([string]$s) {
  $d = $s.ToLower().Replace([string][char]0x0111, 'd').Normalize([Text.NormalizationForm]::FormD)
  $sb = New-Object Text.StringBuilder
  foreach ($c in $d.ToCharArray()) {
    if ([Globalization.CharUnicodeInfo]::GetUnicodeCategory($c) -ne 'NonSpacingMark' -and ($c -match '[a-z0-9]')) { [void]$sb.Append($c) }
  }
  $sb.ToString()
}
function TimUngDung([string]$ten) {
  $ch = [IO.File]::ReadAllText((Join-Path $dir 'cauhinh.json'), [Text.Encoding]::UTF8) | ConvertFrom-Json
  $muc = Gon $ten; $tot = $null; $dai = 0
  foreach ($u in $ch.ungDung) { foreach ($g in $u.goi) {
    $gg = Gon $g
    if ($gg -and ($muc -eq $gg -or $muc.Contains($gg)) -and $gg.Length -gt $dai) { $tot = $u; $dai = $gg.Length }
  } }
  return $tot
}

function ThucHien([string]$a, [string]$v) {
  switch ($a) {
    'ping' { return 'ok' }
    'moten' {
      $u = TimUngDung $v
      if (-not $u) { throw 'khongco' }
      ThucHien 'mo' $u.mo | Out-Null
      return [string]$u.ten
    }
    'mo' {
      $t = [Environment]::ExpandEnvironmentVariables($v)
      if ($t -like '*|*') { $p = $t.Split('|', 2); Start-Process -FilePath $p[0] -ArgumentList $p[1] }
      else { Start-Process -FilePath $t }
      return 'ok'
    }
    'tat'      { & shutdown.exe /s /t 15 | Out-Null; return 'ok' }
    'khoidong' { & shutdown.exe /r /t 15 | Out-Null; return 'ok' }
    'huy'      { & shutdown.exe /a | Out-Null; return 'ok' }
    'khoa'     { Start-Process rundll32.exe 'user32.dll,LockWorkStation'; return 'ok' }
    'ngu'      { return 'sau' }
    'tang'     { 1..5 | ForEach-Object { $wsh.SendKeys([string][char]175) }; return 'ok' }
    'giam'     { 1..5 | ForEach-Object { $wsh.SendKeys([string][char]174) }; return 'ok' }
    'camtieng' { $wsh.SendKeys([string][char]173); return 'ok' }
    'chup'     { return (ChupManHinh) }
    'go' {
      Set-Clipboard -Value $v
      Start-Sleep -Milliseconds 120
      $wsh.SendKeys('^v')
      return 'ok'
    }
    'phim'     { $wsh.SendKeys($v); return 'ok' }
    'manhinhchinh' { (New-Object -ComObject Shell.Application).MinimizeAll(); return 'ok' }
    'thoat'    { return 'sau' }
    default    { throw "Lenh khong ho tro: $a" }
  }
}

$l = New-Object System.Net.HttpListener
$l.Prefixes.Add("$goc/")
try { $l.Start() } catch { Ghi ("Khong mo duoc cong $port : " + $_.Exception.Message); exit }
Ghi 'Khoi dong may chu tro ly.'

while ($l.IsListening) {
  $ctx = $null
  try {
    $ctx = $l.GetContext()
    $req = $ctx.Request
    $duong = $req.Url.AbsolutePath

    if ($req.HttpMethod -eq 'GET' -and ($duong -eq '/' -or $duong -eq '/index.html')) {
      $html = [IO.File]::ReadAllText((Join-Path $dir 'index.html'), [Text.Encoding]::UTF8).Replace('__TOKEN__', $token)
      Tra $ctx 200 'text/html; charset=utf-8' ($utf8.GetBytes($html)); continue
    }
    if ($req.HttpMethod -eq 'GET' -and $duong -eq '/cauhinh.json') {
      Tra $ctx 200 'application/json; charset=utf-8' ([IO.File]::ReadAllBytes((Join-Path $dir 'cauhinh.json'))); continue
    }
    if ($req.HttpMethod -eq 'POST' -and $duong -eq '/lenh') {
      $origin = $req.Headers['Origin']
      if (($origin -and $origin -ne $goc) -or $req.Headers['X-Token'] -ne $token) {
        TraJson $ctx @{ ok = $false; loi = 'tu choi' } 403; continue
      }
      $sr = New-Object IO.StreamReader($req.InputStream, [Text.Encoding]::UTF8)
      $body = $sr.ReadToEnd() | ConvertFrom-Json
      $a = [string]$body.a; $v = [string]$body.v
      Ghi ("Lenh: $a  $v")
      try {
        $kq = ThucHien $a $v
        TraJson $ctx @{ ok = $true; kq = $kq }
        if ($a -eq 'ngu')   { Start-Sleep -Seconds 3; [System.Windows.Forms.Application]::SetSuspendState('Suspend', $false, $false) | Out-Null }
        if ($a -eq 'thoat') { Ghi 'Tat may chu tro ly.'; $l.Stop(); break }
      } catch {
        Ghi ("Loi: " + $_.Exception.Message)
        TraJson $ctx @{ ok = $false; loi = $_.Exception.Message } 200
      }
      continue
    }
    Tra $ctx 404 'text/plain' ($utf8.GetBytes('404'))
  } catch {
    Ghi ("Loi may chu: " + $_.Exception.Message)
    try { if ($ctx) { $ctx.Response.Abort() } } catch {}
  }
}
