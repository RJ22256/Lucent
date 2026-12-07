<#
  Builds Lucent-Setup-<version>.exe (packaging/setup/Lucent-Setup.iss, Inno Setup 6.7.1) from the release folder
  packaging/make-release.ps1 leaves beside the zip (dist\Lucent-<version>-win64) and Lucent's NVIDIA runtime package
  (packaging/runtime/make-runtime.ps1), which Setup carries inside. The runtime package hashes come from the
  Install-Lucent.ps1 in that folder, so Setup and the zip's installer pin the same files.
  Used by .github/workflows/build-windows.yml and .github/workflows/setup-check.yml.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Stage,
    [Parameter(Mandatory)][string]$Version,
    # Lucent-Runtime-NVIDIA-<version>.zip, carried inside Setup.
    [Parameter(Mandatory)][string]$RuntimeZip,
    [string]$OutDir = 'dist'
)
$ErrorActionPreference = 'Stop'
$innoVersion = '6.7.1'

$stagePath = (Resolve-Path $Stage).Path
if (-not (Test-Path (Join-Path $stagePath 'Lucent-files\Lucent.exe'))) { throw "$stagePath has no Lucent-files\Lucent.exe" }
$installer = Get-Content (Join-Path $stagePath 'Install-Lucent.ps1') -Raw
$sha = @{}
foreach ($gpu in 'NVIDIA', 'AMD') {
    if ($installer -notmatch ("'" + $gpu + "'\s*=\s*'([0-9A-Fa-f]{64}|none)'")) { throw "Install-Lucent.ps1 has no pinned SHA-256 for $gpu" }
    $sha[$gpu] = $Matches[1]
}
if ($installer -notmatch "(?m)^\`$RuntimeRepo = '([^']+)'") { throw 'Install-Lucent.ps1 names no runtime repository' }
$runtimeRepo = $Matches[1]
if ($installer -notmatch "(?m)^\`$RuntimeTag = '([^']+)'") { throw 'Install-Lucent.ps1 names no runtime release' }
$runtimeTag = $Matches[1]
$runtimePath = (Resolve-Path $RuntimeZip).Path
if ((Split-Path $runtimePath -Leaf) -ne "Lucent-Runtime-NVIDIA-$Version.zip") { throw "$runtimePath is not Lucent-Runtime-NVIDIA-$Version.zip" }
if ((Get-FileHash $runtimePath -Algorithm SHA256).Hash -ne $sha['NVIDIA'].ToUpperInvariant()) { throw "$runtimePath is not the runtime package Install-Lucent.ps1 pins" }
# How much the experimental extras (NVIDIA) download from Veyra's release, for Setup's words.
$extrasJson = Get-Content (Join-Path $stagePath 'Lucent-runtime-extras.json') -Raw | ConvertFrom-Json
$extrasMb = [Math]::Max(1, [Math]::Ceiling((($extrasJson.NVIDIA.files | Measure-Object -Property csize -Sum).Sum) / 1MB))
if ($installer -notmatch [regex]::Escape("`$PushFpsVersion = '$Version'")) { throw "Install-Lucent.ps1 was filled for another version than $Version" }

# Inno Setup, the pinned version (Chocolatey), so every build makes the same setup.
$iscc = Join-Path ${env:ProgramFiles(x86)} 'Inno Setup 6\ISCC.exe'
$have = (Test-Path $iscc) -and ((Get-Item $iscc).VersionInfo.ProductVersion -like "$innoVersion*")
if (-not $have) {
    Write-Host "Installing Inno Setup $innoVersion"
    & choco install innosetup --version=$innoVersion --allow-downgrade -y --no-progress
    if ($LASTEXITCODE -ne 0) { throw "Inno Setup $innoVersion could not be installed (choco exit $LASTEXITCODE)" }
}
if (-not (Test-Path $iscc)) { throw "ISCC.exe not found at $iscc" }
Write-Host "Inno Setup $((Get-Item $iscc).VersionInfo.ProductVersion)"

New-Item -ItemType Directory -Force $OutDir | Out-Null
$out = (Resolve-Path $OutDir).Path
$repo = if ($env:GITHUB_REPOSITORY) { $env:GITHUB_REPOSITORY } else { 'RJ22256/Lucent' }
& $iscc "/DAppVersion=$Version" "/DPayload=$stagePath" "/DRuntimeNvidia=$runtimePath" "/DRuntimeRepo=$runtimeRepo" `
    "/DRuntimeTag=$runtimeTag" "/DShaNvidia=$($sha['NVIDIA'])" "/DShaAmd=$($sha['AMD'])" "/DExtrasMb=$extrasMb" `
    "/DSourceRepo=$repo" "/DOutputDir=$out" `
    (Join-Path $PSScriptRoot 'Lucent-Setup.iss')
if ($LASTEXITCODE -ne 0) { throw "ISCC failed (exit $LASTEXITCODE)" }

$exe = Join-Path $out "Lucent-Setup-$Version.exe"
if (-not (Test-Path $exe)) { throw "$exe was not made" }
$hash = (Get-FileHash $exe -Algorithm SHA256).Hash
"$hash  Lucent-Setup-$Version.exe" | Set-Content -Path "$exe.sha256" -Encoding ASCII
Get-Item $exe | Format-List Name, Length
Write-Host "SHA-256 $hash"
