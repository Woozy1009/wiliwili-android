# 自动重试克隆 wiliwili(yoga 分支)�?borealis(wiliwili 分支)
# 用法: powershell -ExecutionPolicy Bypass -File fetch-repo.ps1
$ErrorActionPreference = 'Continue'
$env:GIT_SSL_NO_VERIFY = '1'

$repos = @(
    @{
        url  = 'https://github.com/xfangfang/wiliwili.git'
        dest = 'D:\DSH\wiliwili-android\src\wiliwili'
        args = @('clone', '--depth', '1', '--branch', 'yoga', '--single-branch', '--no-recurse-submodules')
        marker = 'D:\DSH\wiliwili-android\src\wiliwili\CMakeLists.txt'
    },
    @{
        url  = 'https://github.com/xfangfang/borealis.git'
        dest = 'D:\DSH\wiliwili-android\src\borealis'
        args = @('clone', '--depth', '1', '--branch', 'wiliwili', '--single-branch', '--no-recurse-submodules')
        marker = 'D:\DSH\wiliwili-android\src\borealis\CMakeLists.txt'
    }
)

foreach ($repo in $repos) {
    if (Test-Path $repo.marker) {
        Write-Host "SKIP (already cloned): $($repo.dest)"
        continue
    }
    $attempt = 0
    while ($attempt -lt 15) {
        $attempt++
        Write-Host "[try $attempt] cloning $($repo.url) ..."
        if (Test-Path $repo.dest) { Remove-Item -Recurse -Force $repo.dest -ErrorAction SilentlyContinue }
        $cloneArgs = @('-c', 'http.sslBackend=openssl', '-c', 'http.postBuffer=524288000',
                       '-c', 'http.lowSpeedLimit=1000', '-c', 'http.lowSpeedTime=60') +
                     $repo.args + @($repo.url, $repo.dest)
        git @cloneArgs
        if ($LASTEXITCODE -eq 0 -and (Test-Path $repo.marker)) {
            Write-Host "OK: $($repo.dest)"
            break
        }
        Start-Sleep -Seconds 10
    }
    if (-not (Test-Path $repo.marker)) {
        Write-Host "FAILED after retries: $($repo.url)"
    }
}
Write-Host "fetch-repo done"
