$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$js   = Join-Path $root 'tools\v8.js'
$html = Join-Path $root 'public\index.html'
$enc  = New-Object System.Text.UTF8Encoding($false)
$J = [IO.File]::ReadAllText($js, $enc)
$H = [IO.File]::ReadAllText($html, $enc)

if ($J.Contains('/*v27*/')) { Write-Host 'SKIP: v27 sudah terpasang'; exit 0 }
if (-not $J.Contains('/*v26*/')) { throw 'v26 belum terpasang di tools\v8.js' }

$anchor = @'
/*v22*/{const s=document.createElement('style');s.id='v22-css';
'@
$ins = @'
/*v27*/{const s=document.createElement('style');s.id='v27-css';s.textContent='#crb{display:none!important}#app{padding-bottom:0!important}@media(min-width:721px){.nvf{display:block;margin:12px 0 0;padding:8px 12px;border-top:1px solid var(--b);color:var(--m);font:10.5px/1.4 system-ui}.nvf div+div{margin-top:4px}}';document.head.appendChild(s)}
'@

function Count($t, $a) { ([regex]::Matches($t, [regex]::Escape($a))).Count }

$open = '<script id="v8-js">'
$i = $H.IndexOf($open)
if ($i -lt 0) { throw 'Blok <script id="v8-js"> tidak ditemukan' }
$s = $i + $open.Length
$e = $H.IndexOf('</script>', $s)
$old = $H.Substring($s, $e - $s)
$n1 = ($old -replace "`r`n", "`n").Trim()
$n2 = ($J -replace "`r`n", "`n").Trim()
if ($n1 -ne $n2) { throw 'Blok v8-js di index.html berbeda dengan tools\v8.js. Batal.' }

if ((Count $J $anchor) -ne 1) { throw ('Anchor di v8.js cocok ' + (Count $J $anchor) + ' kali, harus 1') }
if ((Count $old $anchor) -ne 1) { throw 'Anchor di index.html tidak cocok tepat 1 kali' }

Copy-Item $js   (Join-Path $env:TEMP 'v8.js.v27.bak') -Force
Copy-Item $html (Join-Path $env:TEMP 'index.html.v27.bak') -Force

$J2 = $J.Replace($anchor, $ins + $anchor)
$H2 = $H.Substring(0, $s) + $old.Replace($anchor, $ins + $anchor) + $H.Substring($e)
[IO.File]::WriteAllText($js, $J2, $enc)
[IO.File]::WriteAllText($html, $H2, $enc)

& node --check $js
if ($LASTEXITCODE -ne 0) {
  Copy-Item (Join-Path $env:TEMP 'v8.js.v27.bak') $js -Force
  Copy-Item (Join-Path $env:TEMP 'index.html.v27.bak') $html -Force
  throw 'node --check gagal, berkas dipulihkan'
}
Write-Host 'OK: v27 terpasang (footer disembunyikan, disclaimer di menu hamburger)'
