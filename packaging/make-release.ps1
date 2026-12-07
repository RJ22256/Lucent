<#
  Builds the Lucent release zip from a finished build (used by .github/workflows/build-windows.yml).

  Zip layout:
    Install-Lucent.cmd        double-click to install
    Install-Lucent.ps1        the installer (Lucent's runtime package hashes pinned in it)
    Lucent-runtime-extras.json  where the installer finds the experimental extras, if asked for
    READ ME FIRST.txt
    Lucent-files\             Lucent.exe, its QML interface, shaders and licence files
    Lucent-files\runtime\experimental\pushflow\   PushFlow: ONNX Runtime + DirectML and the RIFE models
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$BuildDir,
    [Parameter(Mandatory)][string]$Version,
    # Lucent's runtime packages (packaging/runtime/make-runtime.ps1): the release that carries them (repository and
    # tag), their SHA-256 (runtime-sha256.txt) and where the experimental extras are (Lucent-runtime-extras.json).
    [Parameter(Mandatory)][string]$RuntimeRepo,
    [Parameter(Mandatory)][string]$RuntimeTag,
    [Parameter(Mandatory)][string]$RuntimeSums,
    [Parameter(Mandatory)][string]$RuntimeExtras,
    # PushFPS Native, the optional package the installer can add (the repository, its release tag and that
    # release's SHA256SUMS.txt).
    [Parameter(Mandatory)][string]$NativeRepo,
    [Parameter(Mandatory)][string]$NativeTag,
    [Parameter(Mandatory)][string]$NativeSums,
    [string]$OutDir = 'dist',
    # PushFlow's runtime (scripts/pushflow/prepare_runtime.py). Without it PushFlow reports itself unavailable.
    [string]$PushFlowDir = '',
    # Lucent: ReShade64.dll and ReShade-LICENSE.md, built from source by build-windows.yml. With them the package
    # has a reshade folder (with Lucent's shader pack from reshade/); without, Settings says ReShade is not included.
    [string]$ReShadeDir = ''
)
$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot

# SHA-256 of Lucent's runtime packages. NVIDIA's is always there; a release has AMD's too (a quick check may
# leave it out: its installer then says it has no package for AMD).
$sums = @{}
foreach ($line in Get-Content $RuntimeSums) {
    if ($line -match '^([0-9a-fA-F]{64})\s+\*?(.+?)\s*$') { $sums[$Matches[2]] = $Matches[1].ToUpperInvariant() }
}
$hash = @{}
foreach ($gpu in 'NVIDIA', 'AMD') {
    $name = "Lucent-Runtime-$gpu-$Version.zip"
    if ($sums.ContainsKey($name)) { $hash[$gpu] = $sums[$name] }
    elseif ($gpu -eq 'NVIDIA' -or $Version -match '^\d+\.\d+\.\d+$') { throw "$RuntimeSums has no entry for $name" }
    else { $hash[$gpu] = 'none'; Write-Warning "No $name`: this test build cannot install on $gpu graphics cards" }
}
if (-not (Test-Path $RuntimeExtras)) { throw "$RuntimeExtras is missing" }

# SHA-256 of PushFPS Native's package, from its release's own SHA256SUMS.txt.
$nativeName = "PushFPS-Native-$($NativeTag.TrimStart('v'))-win64.zip"
$nativeHash = $null
foreach ($line in Get-Content $NativeSums) {
    if ($line -match '^([0-9a-fA-F]{64})\s+\*?(.+?)\s*$' -and $Matches[2] -eq $nativeName) { $nativeHash = $Matches[1].ToUpperInvariant() }
}
if (-not $nativeHash) { throw "PushFPS Native's SHA256SUMS.txt has no entry for $nativeName" }

$name = "Lucent-$Version-win64"
# The exact source of this build: its release tag, else the commit CI built, else the main branch.
$sourceRef = if ($Version -match '^\d+\.\d+\.\d+$') { "v$Version" } elseif ($env:GITHUB_SHA) { $env:GITHUB_SHA } else { 'main' }
$stage = Join-Path $OutDir $name
$files = Join-Path $stage 'Lucent-files'
if (Test-Path $stage) { Remove-Item $stage -Recurse -Force }
New-Item -ItemType Directory -Force $files | Out-Null

# The program and everything built next to it that the runtime package does not already have newer.
Copy-Item (Join-Path $BuildDir 'Lucent.exe') $files
# PushFlowBench: PushFlow timings on the player's graphics card (docs/PUSHFLOW.md), when it was built.
$bench = Join-Path $BuildDir 'LucentFlowBench.exe'
if (Test-Path $bench) { Copy-Item $bench $files } else { Write-Warning 'LucentFlowBench.exe not built: not packaged' }
Copy-Item (Join-Path $repo 'qml') $files -Recurse
$shaders = Join-Path $BuildDir 'shaders'
if (-not (Test-Path $shaders)) { throw "Compiled shaders not found in $shaders" }
Copy-Item $shaders $files -Recurse
# Dolby Vision metadata parsing (libdovi, MIT), when this build has it: the library next to the program and its licence.
$dovi = Join-Path $BuildDir 'dolby_vision.dll'
if (Test-Path $dovi) {
    Copy-Item $dovi $files
    if ($env:LIBDOVI_ROOT -and (Test-Path (Join-Path $env:LIBDOVI_ROOT 'LICENSE'))) {
        New-Item -ItemType Directory -Force (Join-Path $repo 'licenses\libdovi') | Out-Null
        Copy-Item (Join-Path $env:LIBDOVI_ROOT 'LICENSE') (Join-Path $repo 'licenses\libdovi\LICENSE.txt')
    }
}
# The virtual camera: PushFPS's own DirectShow servers for 64 and 32 bit programs and their setup helper
# (src/virtualcam; licences in licenses\virtual-camera, copied with the licenses folder below). Nothing is
# registered by installing PushFPS: the user turns the camera on in Settings.
$camera = Join-Path $BuildDir 'virtualcam'
$cameraFiles = 'pushfps-virtualcam64.dll', 'pushfps-virtualcam32.dll', 'pushfps-camera-setup.exe'
if (@($cameraFiles | Where-Object { -not (Test-Path (Join-Path $camera $_)) }).Count -eq 0) {
    $cameraOut = Join-Path $files 'virtualcam'
    New-Item -ItemType Directory -Force $cameraOut | Out-Null
    foreach ($f in $cameraFiles) { Copy-Item (Join-Path $camera $f) $cameraOut }
} else { Write-Warning 'Virtual camera components not built: not packaged (the app then says the camera is unavailable)' }
foreach ($doc in 'LICENSE', 'NOTICE.md', 'THIRD_PARTY_NOTICES.md') { Copy-Item (Join-Path $repo $doc) $files }
Copy-Item (Join-Path $repo 'README.md') (Join-Path $files 'Lucent-README.md')
Copy-Item (Join-Path $repo 'licenses') $files -Recurse
if ($PushFlowDir) {
    foreach ($f in 'onnxruntime.dll', 'DirectML.dll', 'models\pushflow-fast.onnx', 'models\pushflow-quality.onnx') {
        if (-not (Test-Path (Join-Path $PushFlowDir $f))) { throw "PushFlow runtime incomplete: $f missing in $PushFlowDir" }
    }
    $pushFlow = Join-Path $files 'runtime\experimental\pushflow'
    New-Item -ItemType Directory -Force $pushFlow | Out-Null
    Copy-Item (Join-Path $PushFlowDir '*') $pushFlow -Recurse
    Get-ChildItem $pushFlow -Recurse -File | Format-Table FullName, Length
} else {
    Write-Warning 'No -PushFlowDir: this package has no PushFlow runtime (PushFlow will report itself unavailable).'
}
# Lucent: ReShade (veyra/LucentReShade.h). Shipped switched off: Settings, the Control Center or Setup switch it on.
if ($ReShadeDir -and (Test-Path (Join-Path $ReShadeDir 'ReShade64.dll')) -and (Test-Path (Join-Path $ReShadeDir 'ReShade-LICENSE.md'))) {
    $reshadeOut = Join-Path $files 'reshade'
    Copy-Item (Join-Path $repo 'reshade') $reshadeOut -Recurse
    Copy-Item (Join-Path $ReShadeDir 'ReShade64.dll'), (Join-Path $ReShadeDir 'ReShade-LICENSE.md') $reshadeOut
    foreach ($user in 'ReShade.ini', 'LucentPreset.ini', 'Lucent-ReShade-on.txt') {
        if (Test-Path (Join-Path $reshadeOut $user)) { throw "reshade\$user is the user's own file and must not be in the package" }
    }
    Get-ChildItem $reshadeOut -Recurse -File | Format-Table FullName, Length
} else {
    Write-Warning "No ReShade in $ReShadeDir`: this package has no reshade folder (Settings says ReShade is not included)."
}

# Installer with the pinned values filled in.
$installer = Get-Content (Join-Path $PSScriptRoot 'Install-Lucent.ps1') -Raw
$installer = $installer.Replace('@PUSHFPS_VERSION@', $Version)
$installer = $installer.Replace('@RUNTIME_REPO@', $RuntimeRepo)
$installer = $installer.Replace('@RUNTIME_TAG@', $RuntimeTag)
$installer = $installer.Replace('@RUNTIME_SHA256_NVIDIA@', $hash['NVIDIA'])
$installer = $installer.Replace('@RUNTIME_SHA256_AMD@', $hash['AMD'])
$installer = $installer.Replace('@NATIVE_REPO@', $NativeRepo)
$installer = $installer.Replace('@NATIVE_TAG@', $NativeTag)
$installer = $installer.Replace('@NATIVE_SHA256@', $nativeHash)
if ($installer -match '@[A-Z0-9_]+@') { throw "Unfilled placeholder in installer: $($Matches[0])" }
# UTF-8 with BOM so Windows PowerShell 5.1 reads non-ASCII text correctly.
[IO.File]::WriteAllText((Join-Path $stage 'Install-Lucent.ps1'), $installer, (New-Object Text.UTF8Encoding $true))
Copy-Item (Join-Path $PSScriptRoot 'Install-Lucent.cmd') $stage
Copy-Item $RuntimeExtras (Join-Path $stage 'Lucent-runtime-extras.json')

# Lucent: the repository this release comes from (GitHub Actions sets GITHUB_REPOSITORY).
$ownRepo = if ($env:GITHUB_REPOSITORY) { $env:GITHUB_REPOSITORY } else { 'RJ22256/Lucent' }
# Where the installer puts this build (Install-PushFPS.ps1): a release in the usual folder, a test build beside it.
$installsTo = 'installs Lucent to %LOCALAPPDATA%\Programs\Lucent with Start menu and desktop shortcuts.'
$removeBy = 'or delete %LOCALAPPDATA%\Programs\Lucent and the Lucent shortcuts.'
if ($Version -notmatch '^\d+\.\d+\.\d+$') {
    $installsTo = 'installs this test build to %LOCALAPPDATA%\Programs\Lucent-test with shortcuts of its own ("Lucent test"). The Lucent you have is not changed; the test build starts with a copy of its settings.'
    $removeBy = 'or delete %LOCALAPPDATA%\Programs\Lucent-test and the "Lucent test" shortcuts.'
}

@"
Lucent $Version
================

Install
  1. Extract this whole zip to a folder (right-click, Extract All).
  2. Double-click Install-Lucent.cmd.

  The installer downloads Lucent's runtime package (about 750 MB, NVIDIA or AMD to match your graphics
  card) from https://github.com/$RuntimeRepo/releases/tag/$RuntimeTag , checks its SHA-256,
  and $installsTo
  Lucent-Setup.exe from the same release has the NVIDIA package inside and downloads nothing.
  No administrator rights are needed.

  Windows may warn that the file comes from the internet or an unknown publisher (Lucent is not code
  signed). Choose "More info" and "Run anyway" if you downloaded this zip from
  https://github.com/$ownRepo/releases .

Uninstall
  Run Install-Lucent.cmd -Uninstall from a command prompt in this folder,
  $removeBy

Pinned runtime package hashes (SHA-256)
  NVIDIA: $($hash['NVIDIA'])
  AMD:    $($hash['AMD'])

License
  Lucent is free software under the GNU GPL-3.0 and comes with ABSOLUTELY NO WARRANTY. It is a modified
  version of PushFPS by DosukaSOL (https://github.com/DosukaSOL/PushFPS), which is a modified version of
  Veyra by Likely7 (https://github.com/Likely7/Veyra-NRVideo). The license, the modification notices and
  third-party notices are in Lucent-files (LICENSE, NOTICE.md, THIRD_PARTY_NOTICES.md).
  Source code of this release: https://github.com/$ownRepo/tree/$sourceRef
"@ | Set-Content -Path (Join-Path $stage 'READ ME FIRST.txt') -Encoding UTF8

$zip = Join-Path $OutDir "$name.zip"
if (Test-Path $zip) { Remove-Item $zip -Force }
Compress-Archive -Path (Join-Path $stage '*') -DestinationPath $zip -CompressionLevel Optimal
$sha = (Get-FileHash $zip -Algorithm SHA256).Hash
"$sha  $name.zip" | Set-Content -Path (Join-Path $OutDir "$name.zip.sha256") -Encoding ASCII
Write-Host "Created $zip"
Write-Host "SHA-256 $sha"
