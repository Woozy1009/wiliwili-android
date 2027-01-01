# One-time setup for wiliwili-android native build.
# Creates junctions: app/jni/borealis -> src/borealis, app/jni/wiliwili -> src/wiliwili,
# app/jni/SDL -> borealis extern SDL. Copies launcher icons from borealis demo.
# Run:  powershell -ExecutionPolicy Bypass -File setup.ps1
$ErrorActionPreference = 'Stop'
$jni = Split-Path -Parent $MyInvocation.MyCommand.Path
$root = Split-Path -Parent (Split-Path -Parent $jni)   # wiliwili-android/
$srcRoot = Split-Path -Parent $root                     # D:\DSH\
$borealis = Join-Path $srcRoot 'src\borealis'
$wiliwili = Join-Path $srcRoot 'src\wiliwili'

function Link-IfMissing($link, $target) {
    if (Test-Path $link) { Write-Host "SKIP $link"; return }
    if (-not (Test-Path $target)) { Write-Host "MISSING target: $target"; return }
    New-Item -ItemType Junction -Path $link -Target $target | Out-Null
    Write-Host "LINK $link -> $target"
}

Link-IfMissing (Join-Path $jni 'borealis') $borealis
Link-IfMissing (Join-Path $jni 'wiliwili') $wiliwili

$sdlSrc = Join-Path $borealis 'library\lib\extern\SDL'
$sdlDst = Join-Path $jni 'SDL'
if (-not (Test-Path $sdlDst)) {
    if (Test-Path (Join-Path $sdlSrc 'CMakeLists.txt')) {
        New-Item -ItemType Junction -Path $sdlDst -Target $sdlSrc | Out-Null
        Write-Host "LINK SDL -> $sdlSrc"
    } else {
        Write-Host "SDL sources missing at $sdlSrc"
    }
} else {
    Write-Host "SKIP SDL"
}

# launcher icons from borealis demo
foreach ($d in @('mdpi','hdpi','xhdpi','xxhdpi','xxxhdpi')) {
    $src = Join-Path $borealis "android-project\app\src\main\res\mipmap-$d\ic_launcher.png"
    $dstDir = Join-Path $root "app\src\main\res\mipmap-$d"
    if ((Test-Path $src) -and -not (Test-Path (Join-Path $dstDir 'ic_launcher.png'))) {
        New-Item -ItemType Directory -Force -Path $dstDir | Out-Null
        Copy-Item $src (Join-Path $dstDir 'ic_launcher.png')
        Write-Host "icon $d"
    }
}
Write-Host "setup done"