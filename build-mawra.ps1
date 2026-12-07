# Build APK Mawra POS dengan nama file rapi, hasil di folder dist\
#
# Pemakaian:
#   .\build-mawra.ps1                  -> APK per jenis prosesor (kecil, untuk HP/tablet modern)
#   .\build-mawra.ps1 -Universal       -> SATU APK yang jalan di semua perangkat (untuk diunduh dari web)
#   .\build-mawra.ps1 -Server "https://domainmu.com"
param(
    [string]$Server = "https://mawra.id",
    [switch]$Universal
)

$ErrorActionPreference = "Stop"

# Versi diambil dari pubspec.yaml (bagian sebelum tanda +)
$line = Select-String -Path "pubspec.yaml" -Pattern '^version:\s*(\S+)' | Select-Object -First 1
$version = if ($line) { $line.Matches[0].Groups[1].Value.Split('+')[0] } else { "1.0.0" }

$src = "build\app\outputs\flutter-apk"
$dist = "dist"
New-Item -ItemType Directory -Force -Path $dist | Out-Null

if ($Universal) {
    flutter build apk --release --dart-define=JAYA_SERVER_URL=$Server
    if ($LASTEXITCODE -ne 0) { throw "Build gagal, lihat pesan error di atas." }

    $target = Join-Path $dist "Mawra-POS-Beta-v$version.apk"
    Copy-Item "$src\app-release.apk" $target -Force
    Write-Host "OK  $target"
    Write-Host ""
    Write-Host "APK universal ini jalan di semua HP/tablet Android (ukuran lebih besar)."
}
else {
    flutter build apk --release --split-per-abi --dart-define=JAYA_SERVER_URL=$Server
    if ($LASTEXITCODE -ne 0) { throw "Build gagal, lihat pesan error di atas." }

    Get-ChildItem "$src\app-*-release.apk" | ForEach-Object {
        $abi = $_.Name -replace '^app-(.+)-release\.apk$', '$1'
        $target = Join-Path $dist "Mawra-POS-Beta-v$version-$abi.apk"
        Copy-Item $_.FullName $target -Force
        Write-Host "OK  $target"
    }
    Write-Host ""
    Write-Host "Untuk HP Android modern pakai file: Mawra-POS-Beta-v$version-arm64-v8a.apk"
}
