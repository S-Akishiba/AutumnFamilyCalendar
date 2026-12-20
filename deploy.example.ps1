# deploy.example.ps1 - 家族カレンダーを aitakt.gardenas.net/family/ に置く
# deploy.ps1 という名前でコピーして $TOKEN に BackYard のデプロイ用トークンを入れる（deploy.ps1 はコミットしない）
# このフォルダ（リポジトリのいちばん上）＝ サーバーの aitakt/family フォルダ
# BackYard の受け取り口（api/deploy_receiver.php）が「aitakt/」で始まるパスを aitakt のフォルダに書き込む
# 使い方: .\deploy.ps1 -Files "tv.js"   … 指定したものだけ（複数は "tv.js","lib/family.php"）
#         .\deploy.ps1                 … サーバーに置くもの全部（config.local.php も含む）
# tv-app・tools・.github・.git・*.md・*.ps1・.gitignore はサーバーに置かないので、-Files で指定しても送らない

param(
    [string[]]$Files = @()
)

$TOKEN    = 'change-me'
$BASE_URL = 'https://backyard.gardenas.net/api/deploy_receiver.php'
$LOCAL    = Split-Path $MyInvocation.MyCommand.Path

# サーバーに置かないもの（手元と GitHub だけ）
$LOCAL_ONLY_DIRS  = @('.git', '.github', 'tools', 'tv-app')
$LOCAL_ONLY_FILES = @('*.md', '*.ps1', '.gitignore', '.gitattributes')

function Test-LocalOnly([string]$rel) {
    $top  = ($rel -split '/')[0]
    $leaf = ($rel -split '/')[-1]
    if ($LOCAL_ONLY_DIRS -contains $top) { return $true }
    foreach ($p in $LOCAL_ONLY_FILES) { if ($leaf -like $p) { return $true } }
    return $false
}

if ($Files.Count -gt 0) {
    $targets = $Files
} else {
    $targets = Get-ChildItem $LOCAL -Force |
        Where-Object { $LOCAL_ONLY_DIRS -notcontains $_.Name } |
        ForEach-Object { if ($_.PSIsContainer) { Get-ChildItem $_.FullName -Recurse -File -Force } else { $_ } } |
        ForEach-Object { $_.FullName.Substring($LOCAL.Length + 1) }
}

$ok = 0
$fail = 0
foreach ($rel in $targets) {
    $rel = ($rel -replace '\\', '/') -replace '^family/', ''
    if (Test-LocalOnly $rel) {
        Write-Host "  SKIP  $rel  (local only)" -ForegroundColor Yellow
        continue
    }
    $local_path = Join-Path $LOCAL ($rel -replace '/', '\')
    if (-not (Test-Path $local_path)) {
        Write-Host "  SKIP  $rel" -ForegroundColor Yellow
        continue
    }

    $bytes = [IO.File]::ReadAllBytes($local_path)
    $b64   = [Convert]::ToBase64String($bytes)

    try {
        $res = Invoke-RestMethod `
            -Uri ($BASE_URL + '?token=' + $TOKEN) `
            -Method POST `
            -Body @{ path = ('aitakt/family/' + $rel); content = $b64 } `
            -TimeoutSec 30
        Write-Host "  OK    $rel  ($($res.bytes) bytes)" -ForegroundColor Green
        $ok++
    } catch {
        Write-Host "  FAIL  $rel  $($_.Exception.Message)" -ForegroundColor Red
        $fail++
    }
}

Write-Host ""
Write-Host "Done: $ok ok / $fail failed" -ForegroundColor Cyan
