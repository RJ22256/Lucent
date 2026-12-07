<#
  Lucent installer.

  Lucent runs on its runtime package: Qt, FFmpeg and the NVIDIA / AMD / Intel components, made by Lucent's release
  build from Veyra's official package. Lucent-Setup.exe carries it; otherwise this script downloads it from
  Lucent's own GitHub release. Its SHA-256 is checked against the value pinned when this Lucent release was
  built; then it is unpacked and Lucent is added on top. Only the optional experimental extras (NVIDIA NR on
  RTX 20 / 30 / 40) come from Veyra's release, and only if you ask for them.
  No administrator rights are needed: everything goes into your user folder.

  Usage (normally just double-click Install-Lucent.cmd):
    Install-Lucent.ps1 [-Gpu Auto|NVIDIA|AMD] [-InstallDir <folder>] [-NoShortcuts] [-NoLaunch] [-RuntimeZip <zip>]
                        [-ExperimentalExtras Ask|Yes|No] [-Native Ask|Yes|No]
    Install-Lucent.ps1 -Uninstall [-InstallDir <folder>]
    Install-Lucent.ps1 -NativeOnly | -RemoveNative [-InstallDir <folder>]

  PushFPS Native (frame generation, HDR and a live menu for single-player PC games) is an optional package:
  -Native Yes installs it beside Lucent (in <folder>\native), Ask asks when there is someone to ask, No
  (Lucent's default: it is a capture card viewer) leaves it out, and an install that already has it
  updates it. -NativeOnly installs or updates only that package
  and -RemoveNative takes it out (Lucent's Settings run these on the copy of this script beside
  Lucent.exe). It is downloaded from PushFPS Native's own GitHub release and checked against the SHA-256
  pinned when this Lucent release was built.

  A test build (a version that is not a release's X.Y.Z) never installs over the Lucent that is there:
  unless -InstallDir names a folder, it goes to %LOCALAPPDATA%\Programs\Lucent-test, its shortcuts are
  called "Lucent test", and it starts with a copy of the installed Lucent's settings.

  Works with Windows PowerShell 5.1 and PowerShell 7.
#>
[CmdletBinding()]
param(
    [ValidateSet('Auto', 'NVIDIA', 'AMD')]
    [string]$Gpu = 'Auto',
    [string]$InstallDir = (Join-Path $env:LOCALAPPDATA 'Programs\Lucent'),
    [switch]$NoShortcuts,
    [switch]$NoLaunch,
    # The experimental extras, whose NVIDIA files fall outside NVIDIA's licence (see below): NVIDIA NR on RTX 20 / 30 /
    # 40. Yes (Lucent's default, as PushFPS's installer brought them with Veyra's package): fetched quietly, and an
    # install that cannot fetch them goes on without them. Ask: a question in a console window. No: left out.
    [ValidateSet('Ask', 'Yes', 'No')]
    [string]$ExperimentalExtras = 'Yes',
    # Lucent's runtime package, already here (Lucent-Setup.exe passes the one it carries). Without it the package
    # next to this script is used, else the one downloaded earlier, else it is downloaded from Lucent's release.
    [string]$RuntimeZip = '',
    [switch]$Uninstall,
    # PushFPS Native, the optional package for PC games (see above). Lucent: not offered unless asked for.
    [ValidateSet('Ask', 'Yes', 'No')]
    [string]$Native = 'No',
    [switch]$NativeOnly,
    [switch]$RemoveNative,
    # Signed in-app updates (src/ui/UpdateChecker.cpp): the running PushFPS that started this
    # installer; it quits right after, and the copy waits until it has (at most a minute).
    [int]$WaitForPid = 0
)

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'

# Windows PowerShell that was started from PowerShell 7 (PushFPS launched from a PowerShell 7 window, or
# by a tool running under it, then updating itself) inherits PowerShell 7's module path and cannot load
# its own modules: "Get-FileHash is not recognized", and the update stopped there with its window
# closing at once (found by the update test in CI, November 2026). Use Windows PowerShell's own paths.
if ($PSVersionTable.PSVersion.Major -le 5 -and $env:PSModulePath -match '\\PowerShell\\') {
    $env:PSModulePath = @(
        (Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'WindowsPowerShell\Modules'),
        (Join-Path $env:ProgramFiles 'WindowsPowerShell\Modules'),
        (Join-Path $PSHOME 'Modules')) -join ';'
}

# Filled in by packaging/make-release.ps1 when the release is built.
$PushFpsVersion = '@PUSHFPS_VERSION@'
# Lucent's own runtime packages: the release that carries them, and their SHA-256 ("none" when this build has none).
$RuntimeRepo = '@RUNTIME_REPO@'
$RuntimeTag = '@RUNTIME_TAG@'
$RuntimeSha256 = @{
    'NVIDIA' = '@RUNTIME_SHA256_NVIDIA@'
    'AMD'    = '@RUNTIME_SHA256_AMD@'
}
$NativeRepo = '@NATIVE_REPO@'
$NativeTag = '@NATIVE_TAG@'
$NativeSha256 = '@NATIVE_SHA256@'

$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$filesDir = Join-Path $here 'Lucent-files'
# A test build (its version is not a release's X.Y.Z) never installs over the PushFPS that is there. Unless a
# folder is named it goes into a folder of its own; its shortcuts have their own name whatever the folder; and
# in its own folder it starts with a copy of the installed PushFPS's settings, which is only read.
# (23 November 2026: a private test build, double-clicked, replaced the owner's own PushFPS.)
$TestBuild = $PushFpsVersion -notmatch '^\d+\.\d+\.\d+$'
$MainDir = Join-Path $env:LOCALAPPDATA 'Programs\Lucent'
$OwnFolder = $TestBuild -and -not $PSBoundParameters.ContainsKey('InstallDir')
if ($OwnFolder) { $InstallDir = Join-Path $env:LOCALAPPDATA 'Programs\Lucent-test' }
$linkName = 'Lucent.lnk'
if ($TestBuild) { $linkName = 'Lucent test.lnk' }
$startMenu = Join-Path ([Environment]::GetFolderPath('Programs')) $linkName
$desktop = Join-Path ([Environment]::GetFolderPath('Desktop')) $linkName

function Step([string]$text) { Write-Host ''; Write-Host "  $text" -ForegroundColor Green }
function Info([string]$text) { Write-Host "    $text" }
function Fail([string]$text) {
    Write-Host ''; Write-Host "  $text" -ForegroundColor Red
    if ($WaitForPid -gt 0) {
        # An update started inside PushFPS: the program has closed by now. Say what happened, start the
        # copy that is still installed and keep this window open so the reason can be read.
        Write-Host '  The update did not finish. You can run it again from Lucent, or download the release by hand.' -ForegroundColor Yellow
        try {
            $existing = Join-Path $InstallDir 'Lucent.exe'
            if ((Test-Path $existing) -and -not (Get-Process -Name 'Lucent' -ErrorAction SilentlyContinue)) { Start-Process -FilePath $existing -WorkingDirectory $InstallDir }
        } catch { }
        if (-not [Console]::IsInputRedirected) { Read-Host '  Press Enter to close this window' | Out-Null }
    }
    exit 1
}

# Anything unexpected ends through Fail too: in an update the window stays open with the reason and the
# installed copy starts again, where it used to close at once with PushFPS already gone.
trap { Fail ("Unexpected error: " + $_.Exception.Message) }

Write-Host ''
Write-Host "  Lucent $PushFpsVersion" -ForegroundColor Green
Write-Host '  Free software under the GPL-3.0'
if ($OwnFolder) {
    Write-Host ''
    Write-Host '  This is a test build. It gets its own folder and its own shortcut ("Lucent test").' -ForegroundColor Yellow
    Write-Host '  The Lucent you have is not changed.' -ForegroundColor Yellow
}

if ($Uninstall) {
    Step 'Removing Lucent'
    foreach ($link in @($startMenu, $desktop)) { if (Test-Path $link) { Remove-Item $link -Force } }
    # A PushFPS folder, or what an earlier removal could not delete of one (the virtual camera's file, loaded by
    # another program): never any other folder.
    $isPushFps = (Test-Path (Join-Path $InstallDir 'Lucent.exe')) -or (Test-Path (Join-Path $InstallDir 'Lucent-VERSION.txt')) -or (Test-Path (Join-Path $InstallDir 'virtualcam\pushfps-virtualcam64.dll'))
    if ($isPushFps) {
        try { Remove-Item $InstallDir -Recurse -Force -ErrorAction Stop }
        catch { Fail "Not everything in $InstallDir could be removed: a file is in use. If the virtual camera was ever switched on, the programs that list cameras (a browser, Discord, OBS) have its file loaded. Close them, then run this again." }
        Info "Removed $InstallDir"
    } else {
        Info "Nothing installed in $InstallDir"
    }
    exit 0
}

# ---- PushFPS Native, the optional package for PC games ----
function Get-FileSha256([string]$path) {
    $sha = [System.Security.Cryptography.SHA256]::Create()
    $stream = [System.IO.File]::OpenRead($path)
    try { return ([System.BitConverter]::ToString($sha.ComputeHash($stream))).Replace('-', '') }
    finally { $stream.Dispose(); $sha.Dispose() }
}
function Install-Native {
    $nativeVersion = $NativeTag.TrimStart('v')
    $nativeAsset = "PushFPS-Native-$nativeVersion-win64.zip"
    $nativeUrl = "https://github.com/$NativeRepo/releases/download/$NativeTag/$nativeAsset"
    $nativeCache = Join-Path $env:TEMP 'Lucent-download'
    New-Item -ItemType Directory -Force $nativeCache | Out-Null
    $nativeZip = Join-Path $nativeCache $nativeAsset
    if (-not ((Test-Path $nativeZip) -and ((Get-FileSha256 $nativeZip) -ieq $NativeSha256))) {
        Step "Downloading Native $nativeVersion (about 1 MB) from its GitHub release"
        Info $nativeUrl
        Remove-Item $nativeZip -Force -ErrorAction SilentlyContinue
        $curl = Join-Path $env:SystemRoot 'System32\curl.exe'
        if (Test-Path $curl) {
            & $curl -L --fail --retry 3 --retry-delay 5 -o $nativeZip $nativeUrl
            if ($LASTEXITCODE -ne 0) { Fail "Downloading Native failed (curl exit $LASTEXITCODE). Check your internet connection and try again." }
        } else {
            Invoke-WebRequest -Uri $nativeUrl -OutFile $nativeZip -UseBasicParsing
        }
        if ((Get-FileSha256 $nativeZip) -ine $NativeSha256) {
            Remove-Item $nativeZip -Force -ErrorAction SilentlyContinue
            Fail 'The downloaded Native does not match the expected SHA-256, so it was deleted. Try again.'
        }
    }
    Info "Native SHA-256 verified: $NativeSha256"
    $nativeStage = Join-Path $env:TEMP ("Lucent-native-" + [guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Force $nativeStage | Out-Null
    try {
        $tarExe = Join-Path $env:SystemRoot 'System32\tar.exe'
        if (Test-Path $tarExe) {
            & $tarExe -xf $nativeZip -C $nativeStage
            if ($LASTEXITCODE -ne 0) { Fail "Unpacking Native failed (tar exit $LASTEXITCODE)." }
        } else {
            Expand-Archive -Path $nativeZip -DestinationPath $nativeStage -Force
        }
        foreach ($need in 'PushFPS Native.exe', 'pushfps-native-dxgi.dll') {
            if (-not (Test-Path -LiteralPath (Join-Path $nativeStage $need))) { Fail "Native's package has an unexpected layout ($need not found)." }
        }
        $nativeTo = Join-Path $InstallDir 'native'
        if (Get-Process -Name 'PushFPS Native' -ErrorAction SilentlyContinue | Where-Object { $_.Path -and $_.Path.StartsWith($nativeTo + '\', [StringComparison]::OrdinalIgnoreCase) }) {
            Fail 'Native is open. Close it, then try again.'
        }
        if (Test-Path $nativeTo) { Remove-Item $nativeTo -Recurse -Force }
        New-Item -ItemType Directory -Force $nativeTo | Out-Null
        Copy-Item -Path (Join-Path $nativeStage '*') -Destination $nativeTo -Recurse -Force
        Set-Content -Path (Join-Path $nativeTo 'PUSHFPS-NATIVE-VERSION.txt') -Value @(
            "PushFPS Native $nativeVersion",
            "From $nativeUrl",
            "SHA-256: $NativeSha256") -Encoding UTF8
        Info "Native installed in $nativeTo"
    } finally {
        Remove-Item $nativeStage -Recurse -Force -ErrorAction SilentlyContinue
    }
}

if ($NativeOnly -or $RemoveNative) {
    if (-not (Test-Path (Join-Path $InstallDir 'Lucent.exe'))) { Fail "No Lucent in $InstallDir." }
    $nativeDir = Join-Path $InstallDir 'native'
    if ($RemoveNative) {
        Step 'Removing Native from Lucent'
        if (Test-Path $nativeDir) {
            try { Remove-Item $nativeDir -Recurse -Force -ErrorAction Stop }
            catch { Fail 'Not everything could be removed: a file of Native is in use. Close Native and try again.' }
        }
        Info 'Games it was installed in keep their dxgi.dll until it is removed from them.'
        exit 0
    }
    Step 'Native'
    Install-Native
    exit 0
}

if (-not (Test-Path (Join-Path $filesDir 'Lucent.exe'))) {
    Fail 'Lucent-files\Lucent.exe is missing. Extract the whole zip first, then run the installer from that folder.'
}

if ([Environment]::OSVersion.Version.Major -lt 10 -or -not [Environment]::Is64BitOperatingSystem) {
    Fail 'Lucent needs 64-bit Windows 10 or 11 (Windows 11 recommended).'
}

# Pick the runtime package that matches the graphics card.
if ($Gpu -eq 'Auto') {
    $names = @(Get-CimInstance Win32_VideoController -ErrorAction SilentlyContinue | ForEach-Object { $_.Name })
    if ($names -match 'NVIDIA') { $Gpu = 'NVIDIA' } else { $Gpu = 'AMD' }
    Step "Graphics card: $(($names | Where-Object { $_ }) -join ', ')"
    if ($Gpu -eq 'AMD') { Info 'No NVIDIA card found: using the AMD / Intel package (FSR and XeSS frame generation).' }
}

# Lucent's own runtime package (packaging/runtime): Qt, FFmpeg and the graphics vendors' own runtimes, made by
# Lucent's release build from Veyra's official package and carried by Lucent's release (and inside
# Lucent-Setup.exe, which passes it as -RuntimeZip). Nothing of it is downloaded from Veyra.
$asset = "Lucent-Runtime-$Gpu-$PushFpsVersion.zip"
$expected = $RuntimeSha256[$Gpu]
if ($expected -notmatch '^[0-9A-Fa-f]{64}$') { Fail "This build of Lucent has no runtime package for $Gpu graphics cards." }
$url = "https://github.com/$RuntimeRepo/releases/download/$RuntimeTag/$asset"
$cacheDir = Join-Path $env:TEMP 'Lucent-download'
New-Item -ItemType Directory -Force $cacheDir | Out-Null

# SHA-256 through .NET: no PowerShell module is needed for it (see the module path note at the top).
function Get-Sha256([string]$path) {
    $sha = [System.Security.Cryptography.SHA256]::Create()
    $stream = [System.IO.File]::OpenRead($path)
    try { return ([System.BitConverter]::ToString($sha.ComputeHash($stream))).Replace('-', '') }
    finally { $stream.Dispose(); $sha.Dispose() }
}
$curl = Join-Path $env:SystemRoot 'System32\curl.exe'
function Get-Url([string]$from, [string]$to, [string]$range) {
    if (Test-Path $curl) {
        $curlArgs = @('-L', '--fail', '--retry', '3', '--retry-delay', '5', '-o', $to)
        if ($range) { $curlArgs = @('-r', $range, '--silent', '--show-error') + $curlArgs } else { $curlArgs = @('-C', '-') + $curlArgs }
        & $curl @curlArgs $from
        return $LASTEXITCODE -eq 0
    }
    if ($range) { return $false }
    try { Invoke-WebRequest -Uri $from -OutFile $to -UseBasicParsing; return $true } catch { return $false }
}

if ($RuntimeZip) {
    $zip = (Resolve-Path -LiteralPath $RuntimeZip).Path
    Step "Using the runtime package $(Split-Path $zip -Leaf)"
    if ((Get-Sha256 $zip) -ine $expected) { Fail "$zip is not the runtime package this Lucent was built with (SHA-256 differs)." }
} elseif (Test-Path (Join-Path $here $asset)) {
    $zip = Join-Path $here $asset
    Step "Using the runtime package next to the installer"
    if ((Get-Sha256 $zip) -ine $expected) { Fail "$asset next to the installer does not match the expected SHA-256." }
} else {
    $zip = Join-Path $cacheDir $asset
    if ((Test-Path $zip) -and ((Get-Sha256 $zip) -ieq $expected)) {
        Step "Using the runtime package downloaded earlier"
    } else {
        if ($TestBuild) { Info 'A test build''s runtime package is in its build (Lucent-Setup.exe, or the build''s files with -RuntimeZip).' }
        Step "Downloading Lucent's runtime package ($Gpu, about 750 MB) from Lucent's GitHub release"
        Info $url
        if (-not (Get-Url $url $zip '')) { Fail 'Download failed. Check your internet connection and run the installer again; it continues where it stopped.' }
        if ((Get-Sha256 $zip) -ine $expected) {
            Remove-Item $zip -Force -ErrorAction SilentlyContinue
            Fail 'The downloaded file does not match the expected SHA-256, so it was deleted. Run the installer again.'
        }
    }
}
Info "SHA-256 verified: $expected"

# NVIDIA NR on RTX 20 / 30 / 40 cards (and Radeon AI enhancement) needs Veyra's experimental extras: community
# builds of NVIDIA's runtime, outside the terms NVIDIA licenses its files under. Lucent's package leaves them out.
# Asked for, exactly those files are fetched from Veyra's own release: Lucent-runtime-extras.json (made by the
# release build) says where each one lies inside Veyra's package, so only those bytes are downloaded (an HTTP
# range request per file), and each file is checked against its pinned SHA-256.
$extrasInfo = $null
$extrasFile = Join-Path $here 'Lucent-runtime-extras.json'
if (Test-Path $extrasFile) {
    $all = Get-Content -LiteralPath $extrasFile -Raw | ConvertFrom-Json
    if ($all.PSObject.Properties.Name -contains $Gpu) { $extrasInfo = $all.$Gpu }
}
$extras = @()
if ($extrasInfo) { $extras = @($extrasInfo.files) }
$groups = @($extras | Group-Object group | ForEach-Object { [pscustomobject]@{ Rel = $_.Name; Why = $_.Group[0].why } })

function Copy-Slice([string]$from, [long]$offset, [long]$count, [string]$to) {
    $in = [System.IO.File]::OpenRead($from)
    $out = [System.IO.File]::Create($to)
    try {
        $in.Seek($offset, [System.IO.SeekOrigin]::Begin) | Out-Null
        $buffer = New-Object byte[] 1048576
        while ($count -gt 0) {
            $n = $in.Read($buffer, 0, [int][Math]::Min($buffer.Length, $count))
            if ($n -le 0) { throw 'the package ended early' }
            $out.Write($buffer, 0, $n); $count -= $n
        }
    } finally { $out.Dispose(); $in.Dispose() }
}
function Expand-Extra($f, [string]$part, [string]$dest) {
    New-Item -ItemType Directory -Force (Split-Path -Parent $dest) | Out-Null
    if ([int]$f.method -eq 0) { Move-Item -LiteralPath $part -Destination $dest -Force }
    else {
        $in = [System.IO.File]::OpenRead($part)
        $inflate = New-Object System.IO.Compression.DeflateStream($in, [System.IO.Compression.CompressionMode]::Decompress)
        $out = [System.IO.File]::Create($dest)
        try { $inflate.CopyTo($out) } finally { $out.Dispose(); $inflate.Dispose(); $in.Dispose() }
        Remove-Item -LiteralPath $part -Force
    }
    if ((Get-Sha256 $dest) -ine $f.sha256) { Remove-Item -LiteralPath $dest -Force; throw "$($f.rel) from Veyra's release does not match its pinned SHA-256" }
}
# True when every extra is in place; false (and none of them left half there) when they could not be fetched.
function Get-Extras([string]$root) {
    try { Get-ExtrasOrThrow $root | Out-Null; return $true }
    catch {
        foreach ($f in $extras) { Remove-Item (Join-Path $root $f.rel) -Force -ErrorAction SilentlyContinue }
        Info "The experimental extras could not be downloaded ($($_.Exception.Message))."
        Info 'Lucent is installed without them (NVIDIA NR stays off); run the installer again to add them.'
        return $false
    }
}
function Get-ExtrasOrThrow([string]$root) {
    $mb = [Math]::Round((($extras | Measure-Object -Property csize -Sum).Sum) / 1MB, 1)
    Step "Downloading the experimental extras ($mb MB) from Veyra's GitHub release"
    Info $extrasInfo.url
    $work = Join-Path $cacheDir 'extras'
    New-Item -ItemType Directory -Force $work | Out-Null
    $whole = $null
    foreach ($f in $extras) {
        $dest = Join-Path $root $f.rel
        $part = Join-Path $work ([guid]::NewGuid().ToString('N'))
        $first = [long]$f.offset; $last = $first + [long]$f.csize - 1
        if (-not $whole -and (Get-Url $extrasInfo.url $part "$first-$last") -and (Test-Path $part)) {
            $got = (Get-Item $part).Length
            if ($got -eq [long]$f.csize) { Expand-Extra $f $part $dest; continue }
            # A server that sends the whole package instead of the part: it serves every file from here on.
            if ($got -eq [long]$extrasInfo.assetSize -and (Get-Sha256 $part) -ieq $extrasInfo.sha256) { $whole = $part }
            else { Remove-Item -LiteralPath $part -Force -ErrorAction SilentlyContinue }
        }
        if (-not $whole) {
            $whole = Join-Path $cacheDir $extrasInfo.asset
            if (-not ((Test-Path $whole) -and ((Get-Sha256 $whole) -ieq $extrasInfo.sha256))) {
                Info 'Downloading the whole package instead (about 750 MB): a part of it could not be fetched'
                if (-not (Get-Url $extrasInfo.url $whole '') -or (Get-Sha256 $whole) -ine $extrasInfo.sha256) {
                    Remove-Item -LiteralPath $whole -Force -ErrorAction SilentlyContinue
                    throw 'no connection to Veyra''s release'
                }
            }
        }
        Copy-Slice $whole $first ([long]$f.csize) $part
        Expand-Extra $f $part $dest
    }
    Remove-Item -LiteralPath $work -Recurse -Force -ErrorAction SilentlyContinue
}

Step 'Unpacking'
$stage = Join-Path $env:TEMP ("Lucent-stage-" + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Force $stage | Out-Null
try {
    $tar = Join-Path $env:SystemRoot 'System32\tar.exe'
    if (Test-Path $tar) {
        & $tar -xf $zip -C $stage
        if ($LASTEXITCODE -ne 0) { Fail "Unpacking failed (tar exit $LASTEXITCODE)." }
    } else {
        Expand-Archive -Path $zip -DestinationPath $stage -Force
    }
    if (-not (Test-Path (Join-Path $stage 'Lucent-RUNTIME.txt'))) { Fail 'The runtime package has an unexpected layout (Lucent-RUNTIME.txt not found).' }
    $runtimeRoot = $stage

    $keepExtras = $false
    if ($groups.Count) {
        if ($ExperimentalExtras -eq 'Yes') { $keepExtras = $true }
        elseif ($ExperimentalExtras -eq 'Ask' -and -not [Console]::IsInputRedirected) {
            Step 'Optional: the experimental extras'
            foreach ($x in $groups) { Info "- $($x.Why)" }
            Info 'They use NVIDIA files outside the terms NVIDIA licenses them under, so Lucent leaves them out'
            Info 'unless you choose them; chosen, only those files are downloaded from Veyra''s GitHub release.'
            Info 'Everything else works without them, including NVIDIA VFG frame generation. On an RTX 40 card,'
            Info 'NVIDIA NR (AI enhancement) needs them: NVIDIA''s own NR runtime runs on RTX 50 only.'
            $answer = Read-Host '    Install the experimental extras too? [y/N]'
            $keepExtras = $answer -match '^(y|yes|j|ja)$'
        }
    }
    $skipped = @()
    if ($keepExtras) { $keepExtras = Get-Extras $runtimeRoot }
    if ($keepExtras) {
        foreach ($x in $groups) { Info "Installed the experimental extra: $($x.Rel)" }
    } else {
        # Left out: also taken out of the folder if an earlier install placed them.
        foreach ($f in $extras) { Remove-Item (Join-Path $InstallDir $f.rel) -Force -ErrorAction SilentlyContinue }
        foreach ($x in $groups) {
            if ($x.Rel -notmatch '\.(dll|exe)$') { Remove-Item (Join-Path $InstallDir $x.Rel) -Recurse -Force -ErrorAction SilentlyContinue }
            $skipped += "$($x.Rel) ($($x.Why); install with -ExperimentalExtras Yes)"
        }
    }
    foreach ($item in $skipped) { Info "Not installed: $item" }

    Step "Installing to $InstallDir"
    if ($WaitForPid -gt 0) {
        $old = Get-Process -Id $WaitForPid -ErrorAction SilentlyContinue
        if ($old) { Info 'Waiting for Lucent to close'; $old.WaitForExit(60000) | Out-Null }
    }
    # Only a PushFPS running from this very folder: "...\PushFPS" is also how "...\PushFPS-test" begins.
    $installRoot = $InstallDir.TrimEnd('\') + '\'
    $running = Get-Process -Name 'Lucent' -ErrorAction SilentlyContinue | Where-Object { $_.Path -and $_.Path.StartsWith($installRoot, [StringComparison]::OrdinalIgnoreCase) }
    if ($running) { Fail 'Lucent is running. Close it, then run the installer again.' }
    # A test build in its own folder takes a copy of the installed PushFPS's settings, once: never again when
    # the test folder has settings of its own. Decided before anything is copied into the folder.
    $mainData = Join-Path $MainDir 'runtime_local\user-data-2.0.0'
    $ownData = Join-Path $InstallDir 'runtime_local\user-data-2.0.0'
    $copySettings = $OwnFolder -and (Test-Path $mainData) -and -not (Test-Path $ownData)
    New-Item -ItemType Directory -Force $InstallDir | Out-Null
    # /E copies every folder; files already there are replaced, your settings folder
    # (runtime_local\user-data-2.0.0) and other extra files stay.
    # A file that another program holds open cannot be replaced: the folder is then half old and half new, so
    # say which files and that the install has to be run again (it used to say only an exit code).
    # The virtual camera's files are left out here and copied on their own below: they are the one part of
    # this folder that other programs load.
    foreach ($source in @($runtimeRoot, $filesDir)) {
        $copyLog = & robocopy $source $InstallDir /E /XD (Join-Path $source 'virtualcam') /R:2 /W:2 /NFL /NDL /NJH /NJS /NP
        if ($LASTEXITCODE -ge 8) {
            $copyCode = $LASTEXITCODE
            @($copyLog) | Where-Object { $_ -match '\(0x[0-9A-Fa-f]{8}\)' } | Select-Object -First 6 | ForEach-Object { Info ([string]$_).Trim() }
            Fail "Copying files failed (robocopy exit $copyCode), so this install is NOT complete. Close every program that has a file of $InstallDir open (a restart of the PC does it), then run the installer again."
        }
    }
    # The virtual camera. Once it has been switched on, every program that lists cameras (a browser, Discord, OBS)
    # loads its file from this folder and keeps it loaded while that program runs. A loaded file cannot be
    # written over, and until 23 November 2026 that ended the whole install with "Copying files failed", the
    # folder half old and half new. It can be renamed: the old file is moved aside (and removed by a later
    # install, once nothing holds it) and the new one takes its name. A file that cannot even be moved stays as
    # it is, and the install goes on: it is said below.
    $cameraKept = @()
    $cameraFrom = Join-Path $filesDir 'virtualcam'
    if (Test-Path $cameraFrom) {
        $cameraTo = Join-Path $InstallDir 'virtualcam'
        New-Item -ItemType Directory -Force $cameraTo | Out-Null
        foreach ($old in @(Get-ChildItem -LiteralPath $cameraTo -File | Where-Object { $_.Name -like '*.replaced-*' })) {
            try { Remove-Item -LiteralPath $old.FullName -Force -ErrorAction Stop } catch { }
        }
        foreach ($file in @(Get-ChildItem -LiteralPath $cameraFrom -File)) {
            $dest = Join-Path $cameraTo $file.Name
            try { Copy-Item -LiteralPath $file.FullName -Destination $dest -Force -ErrorAction Stop }
            catch {
                try {
                    [System.IO.File]::Move($dest, ($dest + '.replaced-' + [guid]::NewGuid().ToString('N').Substring(0, 8)))
                    Copy-Item -LiteralPath $file.FullName -Destination $dest -Force -ErrorAction Stop
                    Info "In use by another program, so the old file was moved aside: virtualcam\$($file.Name)"
                } catch { $cameraKept += $file.Name }
            }
        }
        foreach ($name in $cameraKept) { Info "Not updated (in use by another program): virtualcam\$name. Close the programs that use a camera and run the installer again." }
    }
    # One program, one name: PushFPS.exe replaces Veyra's launcher in this folder. The runtime package's own
    # updater (since 2.2.1) updates Veyra, not PushFPS, which has its own signed updates: it is not kept.
    foreach ($own in 'veyra_qml_ui.exe', 'veyra_update_worker.exe') {
        Remove-Item (Join-Path $InstallDir $own) -Force -ErrorAction SilentlyContinue
    }
    if ($copySettings) {
        & robocopy $mainData $ownData /E /R:1 /W:1 /NFL /NDL /NJH /NJS /NP | Out-Null
        if ($LASTEXITCODE -ge 8) { Info 'Your settings could not be copied: the test build starts with settings of its own.' } else { Info 'Copied the settings of your Lucent for the test build.' }
    }
    $versionLines = @(
        "Lucent $PushFpsVersion",
        "Runtime: $asset from https://github.com/$RuntimeRepo/releases/tag/$RuntimeTag",
        "Runtime SHA-256: $expected"
    ) + @($skipped | ForEach-Object { "Not installed: $_" })
    Set-Content -Path (Join-Path $InstallDir 'Lucent-VERSION.txt') -Value $versionLines -Encoding UTF8
} finally {
    Remove-Item $stage -Recurse -Force -ErrorAction SilentlyContinue
}

# PushFPS Native: updated when it is there, installed when asked for (or when the answer is yes).
$nativeThere = Test-Path (Join-Path $InstallDir 'native\PushFPS Native.exe')
$wantNative = $Native -eq 'Yes' -or ($nativeThere -and $Native -ne 'No')
# (Never on a build machine, which has no one to answer: GitHub's runners set GITHUB_ACTIONS.)
if (-not $wantNative -and -not $nativeThere -and $Native -eq 'Ask' -and $WaitForPid -le 0 -and -not [Console]::IsInputRedirected -and -not $env:GITHUB_ACTIONS) {
    Step 'Optional: Native for PC games'
    Info 'Frame generation, HDR and a live settings menu for single-player PC games (Direct3D 11 and 12),'
    Info 'set up from Lucent''s Native mode. Only for single-player games without anti-cheat: anti-cheat'
    Info 'software cannot tell it from a cheat, and an account can be banned for it. About 1 MB.'
    $answer = Read-Host '    Install Native too? [y/N]'
    $wantNative = $answer -match '^(y|yes|j|ja)$'
}
if ($wantNative) { Install-Native }
# The copy of this installer beside PushFPS.exe is what Settings runs to add or remove PushFPS Native later.
Copy-Item -LiteralPath $MyInvocation.MyCommand.Path -Destination (Join-Path $InstallDir 'Install-Lucent.ps1') -Force -ErrorAction SilentlyContinue

$target = Join-Path $InstallDir 'Lucent.exe'
if (-not $NoShortcuts) {
    Step 'Adding Start menu and desktop shortcuts'
    $shell = New-Object -ComObject WScript.Shell
    foreach ($link in @($startMenu, $desktop)) {
        $s = $shell.CreateShortcut($link)
        $s.TargetPath = $target
        $s.WorkingDirectory = $InstallDir
        $s.IconLocation = "$target,0"
        $s.Description = 'Lucent: console frame generation'
        if ($TestBuild) { $s.Description = 'Lucent test build' }
        $s.Save()
    }
}

# Windows keeps icons in a cache keyed by file path, so after an update the shortcuts and taskbar can keep
# showing the previous version's icon. Ask Explorer to refresh it (per user, no admin rights, best effort).
try {
    $ie4 = Join-Path $env:WINDIR 'System32\ie4uinit.exe'
    if (Test-Path $ie4) {
        $p = Start-Process -FilePath $ie4 -ArgumentList '-show' -WindowStyle Hidden -PassThru -ErrorAction Stop
        if (-not $p.WaitForExit(10000)) { $p.Kill() }
    }
} catch { }

Step 'Lucent is installed.'
Info "Program: $target"
Info "Remove it any time with: Install-Lucent.cmd -Uninstall"
if ($OwnFolder) { Info "Your own Lucent in $MainDir was not changed. Start this test build with the shortcut ""Lucent test""." }
if (-not $RuntimeZip) { Info "A downloaded package stays in $cacheDir for quick reinstalls; you can delete it." }

if (-not $NoLaunch) { Start-Process -FilePath $target -WorkingDirectory $InstallDir }
exit 0
