# Clone third-party submodules needed by wiliwili (shallow, with retries)
$env:GIT_SSL_NO_VERIFY = '1'
$base = 'D:\DSH\wiliwili-android\src\wiliwili\library'

$repos = @(
    @{ path = 'borealis';         url = 'https://github.com/xfangfang/borealis.git';        branch = 'wiliwili' },
    @{ path = 'QR-Code-generator';url = 'https://github.com/nayuki/QR-Code-generator.git';  branch = 'master' },
    @{ path = 'pystring';         url = 'https://github.com/imageworks/pystring.git';       branch = 'master' },
    @{ path = 'OpenCC';           url = 'https://github.com/xfangfang/OpenCC.git';          branch = 'master' },
    @{ path = 'lunasvg';          url = 'https://github.com/sammycage/lunasvg.git';         branch = 'master' },
    @{ path = 'cpr';              url = 'https://github.com/xfangfang/cpr.git';             branch = 'master' },
    @{ path = 'mongoose';         url = 'https://github.com/xfangfang/mongoose.git';        branch = 'master' },
    @{ path = 'libpdr';           url = 'https://github.com/xfangfang/libpdr.git';          branch = 'master' }
)

foreach ($repo in $repos) {
    $dest = Join-Path $base $repo.path
    if (Test-Path (Join-Path $dest 'CMakeLists.txt')) {
        Write-Host "SKIP $($repo.path)"
        continue
    }
    # reuse borealis cloned by fetch-repo.ps1 via junction
    if ($repo.path -eq 'borealis' -and (Test-Path 'D:\DSH\wiliwili-android\src\borealis\CMakeLists.txt')) {
        New-Item -ItemType Junction -Path $dest -Target 'D:\DSH\wiliwili-android\src\borealis' -ErrorAction SilentlyContinue | Out-Null
        if (Test-Path (Join-Path $dest 'CMakeLists.txt')) { Write-Host "JUNCTION borealis"; continue }
    }
    $attempt = 0
    while ($attempt -lt 20) {
        $attempt++
        Write-Host "[try $attempt] $($repo.path)"
        if (Test-Path $dest) { Remove-Item -Recurse -Force $dest -ErrorAction SilentlyContinue }
        git -c http.sslBackend=openssl clone --depth 1 --branch $repo.branch --single-branch --no-recurse-submodules $repo.url $dest 2>&1 | Out-Null
        if (Test-Path $dest) {
            $hasContent = (Get-ChildItem $dest -Force -ErrorAction SilentlyContinue | Measure-Object).Count -gt 0
            if ($hasContent) { Write-Host "OK $($repo.path)"; break }
        }
        Start-Sleep -Seconds 15
    }
    if (-not (Test-Path $dest)) { Write-Host "FAILED $($repo.path)" }
}
Write-Host "fetch-submodules done"