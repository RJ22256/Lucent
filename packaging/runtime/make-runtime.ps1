<#
  Lucent's own runtime packages, for its release (build-windows.yml) and the setup check (setup-check.yml).

  For each graphics card kind: Veyra's official runtime package is downloaded at the pinned release and checked
  against that release's SHA256SUMS.txt; the experimental extras are found in it the way Install-Lucent.ps1 always
  found them (NVIDIA files that are not NVIDIA-signed originals, and the Radeon AI enhancement folders); then
  runtime_zip.py makes Lucent-Runtime-<GPU>-<version>.zip without them and says where each extra lies in Veyra's
  package. Out:
    <OutDir>\Lucent-Runtime-<GPU>-<version>.zip (+ .sha256)   carried by Lucent's release and inside Lucent-Setup.exe
    <OutDir>\Lucent-runtime-extras.json                       where the installer fetches the extras from, if asked
    <OutDir>\runtime-sha256.txt                               the packages' SHA-256, for make-release.ps1
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$UpstreamRepo,
    [Parameter(Mandatory)][string]$UpstreamTag,
    [Parameter(Mandatory)][string]$UpstreamSums,
    [Parameter(Mandatory)][string]$Version,
    [string[]]$Gpus = @('NVIDIA', 'AMD'),
    [string]$OutDir = 'dist',
    [string]$Work = (Join-Path $env:RUNNER_TEMP 'lucent-runtime'),
    # A release: also the corresponding-source archives Veyra's release publishes for the runtime's (L)GPL parts
    # (FFmpeg and the rest), attached to Lucent's release as they are, since Lucent's release now carries the
    # binaries. Named as Veyra names them, prefixed "Veyra-source-" if they are not already Veyra's.
    [switch]$WithSources
)
$ErrorActionPreference = 'Stop'
if (-not $Work -or $Work -eq 'lucent-runtime') { $Work = Join-Path $env:TEMP 'lucent-runtime' }
New-Item -ItemType Directory -Force $OutDir, $Work | Out-Null
$upstreamVersion = $UpstreamTag.TrimStart('v')
$sums = @{}
foreach ($line in Get-Content $UpstreamSums) {
    if ($line -match '^([0-9a-fA-F]{64})\s+\*?(.+?)\s*$') { $sums[$Matches[2]] = $Matches[1].ToUpperInvariant() }
}
$python = (Get-Command python -ErrorAction SilentlyContinue).Source
if (-not $python) { $python = (Get-Command python3).Source }

$manifest = [ordered]@{ version = 1; lucent = $Version; source = "https://github.com/$UpstreamRepo/releases/tag/$UpstreamTag" }
$shaLines = @()
foreach ($gpu in $Gpus) {
    $asset = "Veyra-$upstreamVersion-$gpu-win64-portable.zip"
    if (-not $sums.ContainsKey($asset)) { throw "SHA256SUMS.txt has no entry for $asset" }
    $expected = $sums[$asset]
    $zip = Join-Path $Work $asset
    if (-not ((Test-Path $zip) -and ((Get-FileHash $zip -Algorithm SHA256).Hash -eq $expected))) {
        Write-Host "Downloading $asset"
        gh release download $UpstreamTag -R $UpstreamRepo -p $asset -D $Work --clobber
        if ($LASTEXITCODE -ne 0) { throw "could not download $asset" }
    }
    $got = (Get-FileHash $zip -Algorithm SHA256).Hash
    if ($got -ne $expected) { throw "$asset is $got, not the pinned $expected" }

    # The extras: found as Install-Lucent.ps1 found them in the unpacked package (signatures need the files).
    $unpacked = Join-Path $Work "unpacked-$gpu"
    if (Test-Path $unpacked) { Remove-Item $unpacked -Recurse -Force }
    New-Item -ItemType Directory -Force $unpacked | Out-Null
    & tar.exe -xf $zip -C $unpacked
    if ($LASTEXITCODE -ne 0) { throw "could not unpack $asset" }
    $exe = Get-ChildItem $unpacked -Recurse -Filter 'veyra_qml_ui.exe' | Select-Object -First 1
    if (-not $exe) { throw "$asset has an unexpected layout (no veyra_qml_ui.exe)" }
    $root = $exe.DirectoryName
    $extras = @()
    if ($gpu -eq 'AMD') {
        foreach ($rel in 'runtime\amd-nr-rdna3', 'runtime\amd-nr') {
            if (Test-Path (Join-Path $root $rel)) { $extras += "$rel\`tAI enhancement on Radeon (runs NVIDIA's model on non-NVIDIA graphics)" }
        }
    }
    foreach ($f in Get-ChildItem $root -Recurse -File -Include *.dll, *.exe) {
        if ($f.VersionInfo.CompanyName -notmatch 'NVIDIA') { continue }
        $rel = $f.FullName.Substring($root.Length).TrimStart('\')
        if ($rel -match '^runtime\\amd-nr') { continue }
        $sig = Get-AuthenticodeSignature -FilePath $f.FullName
        $signer = if ($sig.SignerCertificate) { $sig.SignerCertificate.Subject } else { '' }
        if ($sig.Status -eq 'Valid' -and $signer -match 'NVIDIA') { continue }
        $why = if ($rel -match 'dlssnr') { 'NVIDIA NR (AI enhancement) on RTX 20 / 30 / 40: a community build of NVIDIA''s NR runtime' }
               elseif ($rel -match 'nr-ampere') { 'AI enhancement on RTX 30 (community-modified NVIDIA file)' }
               else { 'community-modified NVIDIA file' }
        $extras += "$rel`t$why"
    }
    $extrasTxt = Join-Path $Work "extras-$gpu.txt"
    Set-Content -Path $extrasTxt -Value $extras -Encoding UTF8
    Write-Host "$gpu experimental extras:"; $extras | ForEach-Object { Write-Host "  $_" }
    Remove-Item $unpacked -Recurse -Force

    $out = Join-Path $OutDir "Lucent-Runtime-$gpu-$Version.zip"
    $json = Join-Path $Work "extras-$gpu.json"
    $url = "https://github.com/$UpstreamRepo/releases/download/$UpstreamTag/$asset"
    & $python -B (Join-Path $PSScriptRoot 'runtime_zip.py') --source $zip --gpu $gpu --version $Version --extras $extrasTxt `
        --url $url --asset-sha256 $expected --out $out --manifest $json
    if ($LASTEXITCODE -ne 0) { throw "runtime_zip.py failed for $gpu" }
    $sha = (Get-FileHash $out -Algorithm SHA256).Hash
    "$sha  $(Split-Path $out -Leaf)" | Set-Content -Path "$out.sha256" -Encoding ASCII
    $shaLines += "$sha  $(Split-Path $out -Leaf)"
    $manifest[$gpu] = Get-Content $json -Raw | ConvertFrom-Json
    Get-Item $out | Format-List Name, Length
    # (Disk space on a build machine: Veyra's package is not needed any more.)
    Remove-Item $zip -Force
    Get-PSDrive -PSProvider FileSystem | Where-Object Used | Format-Table Name, @{ n = 'Free GB'; e = { [int]($_.Free / 1GB) } }
}
if ($WithSources) {
    $names = @(gh release view $UpstreamTag -R $UpstreamRepo --json assets -q '.assets[].name')
    if ($LASTEXITCODE -ne 0) { throw "could not list the assets of $UpstreamRepo $UpstreamTag" }
    $sources = @($names | Where-Object { $_ -match '(?i)source' -and $_ -notmatch '(?i)\.(sha256|sig)$' })
    if (-not $sources.Count) { Write-Host "::warning::$UpstreamRepo $UpstreamTag publishes no source archive: point to its source in the notice" }
    foreach ($name in $sources) {
        gh release download $UpstreamTag -R $UpstreamRepo -p $name -D $OutDir --clobber
        if ($LASTEXITCODE -ne 0) { throw "could not download $name" }
        $target = if ($name -match '^Veyra') { $name } else { "Veyra-source-$name" }
        if ($target -ne $name) { Move-Item (Join-Path $OutDir $name) (Join-Path $OutDir $target) -Force }
        $h = (Get-FileHash (Join-Path $OutDir $target) -Algorithm SHA256).Hash
        if ($sums.ContainsKey($name) -and $sums[$name] -ne $h) { throw "$name is $h, not the $($sums[$name]) its release lists" }
        "$h  $target" | Set-Content -Path (Join-Path $OutDir "$target.sha256") -Encoding ASCII
        Write-Host "Corresponding source for the runtime: $target"
    }
}
$manifest | ConvertTo-Json -Depth 6 | Set-Content -Path (Join-Path $OutDir 'Lucent-runtime-extras.json') -Encoding UTF8
Set-Content -Path (Join-Path $OutDir 'runtime-sha256.txt') -Value $shaLines -Encoding ASCII
Write-Host "Runtime packages for Lucent $Version`:"; $shaLines | ForEach-Object { Write-Host "  $_" }
