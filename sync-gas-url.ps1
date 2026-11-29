# Sinkronkan URL deployment GAS (/exec) ke semua file klien.
# Sumber kebenaran: gas-endpoint.txt (satu baris, URL /exec terbaru).
# Pakai: .\sync-gas-url.ps1   (atau: npm run sync:gas bila Node terinstall)
$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot
$endpoint = ([IO.File]::ReadAllText((Join-Path $root 'gas-endpoint.txt'), [Text.UTF8Encoding]::new($false))).Trim()

if ($endpoint -notmatch '^https://script\.google\.com/macros/s/AKfyc[\w-]+/exec$') {
    Write-Error 'gas-endpoint.txt tidak berisi URL /exec yang valid.'
    exit 1
}

$targets = @('index.html', 'www/index.html', 'flutter/lib/config.dart')
$urlPattern = 'https://script\.google\.com/macros/s/AKfyc[\w-]+/exec'
$drift = 0

foreach ($rel in $targets) {
    $file = Join-Path $root $rel
    $src = [IO.File]::ReadAllText($file, [Text.UTF8Encoding]::new($false))
    $matches = [regex]::Matches($src, $urlPattern)
    $next = [regex]::Replace($src, $urlPattern, [System.Text.RegularExpressions.MatchEvaluator]{ param($m) $endpoint })
    if ($next -ceq $src) {
        Write-Output "OK    $rel (sudah sinkron)"
        continue
    }
    [IO.File]::WriteAllText($file, $next, [Text.UTF8Encoding]::new($false))
    $drift++
    Write-Output "FIXED $rel ($($matches.Count) URL diganti)"
}

Write-Output ($(if ($drift) { "`n$drift file diperbarui." } else { "`nSemua file sudah sinkron." }))

# Salin endpoint ke www/ agar halaman Capacitor bisa fetch('gas-endpoint.txt')
$wwwCopy = Join-Path $root 'www\gas-endpoint.txt'
$wwwSrc = if (Test-Path $wwwCopy) { ([IO.File]::ReadAllText($wwwCopy, [Text.UTF8Encoding]::new($false))).Trim() } else { '' }
if ($wwwSrc -cne $endpoint) {
    [IO.File]::WriteAllText($wwwCopy, $endpoint + "`n", [Text.UTF8Encoding]::new($false))
    Write-Output 'SYNC  www/gas-endpoint.txt'
}
