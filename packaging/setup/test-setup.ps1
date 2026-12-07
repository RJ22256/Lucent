<#
  Runs Lucent-Setup.exe the way a person would, silently: installs into a folder of its own, checks the program,
  the shortcuts and the uninstall entry, runs again over the install (an update), then uninstalls and checks that
  nothing of it is left. Used by .github/workflows/build-windows.yml and .github/workflows/setup-check.yml.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Setup,
    [Parameter(Mandatory)][string]$Version,
    [string]$Dir = 'D:\setup-install',
    [ValidateSet('NVIDIA', 'AMD')][string]$Gpu = 'NVIDIA',
    [string]$LogDir = 'D:\setup-logs',
    # The package has ReShade (its Setup then offers the "reshade" task).
    [switch]$ReShade,
    # Lucent-runtime-extras.json of the package: also installs with the experimental extras (fetched from Veyra's
    # release by byte range) and checks every one of them, then takes them out again.
    [string]$ExtrasManifest = ''
)
$ErrorActionPreference = 'Stop'

$title = if ($Version -match '^\d+\.\d+\.\d+$') { 'Lucent' } else { 'Lucent test' }
$menu = Join-Path ([Environment]::GetFolderPath('Programs')) "$title.lnk"
$desktop = Join-Path ([Environment]::GetFolderPath('Desktop')) "$title.lnk"
$uninstallKeys = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall'
New-Item -ItemType Directory -Force $LogDir | Out-Null
if (Test-Path $Dir) { throw "$Dir is there already: this test needs a folder of its own" }

function Invoke-Setup([string]$name, [string[]]$extra) {
    $log = Join-Path $LogDir "$name.log"
    $arguments = @('/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART', "/LOG=""$log""") + $extra
    Write-Host "$Setup $($arguments -join ' ')"
    $p = Start-Process -FilePath $Setup -ArgumentList ($arguments -join ' ') -Wait -PassThru
    $report = Join-Path $env:TEMP 'Lucent-setup.log'
    if (Test-Path $report) { Copy-Item $report (Join-Path $LogDir "$name-installer.log") -Force }
    if ($p.ExitCode -ne 0) {
        if (Test-Path $log) { Get-Content $log -Tail 60 | Out-Host }
        throw "$name`: Setup exit code $($p.ExitCode)"
    }
}

function Assert-Installed([string]$what) {
    foreach ($f in 'Lucent.exe', 'Lucent-VERSION.txt', 'Install-Lucent.ps1', 'unins000.exe', 'avcodec-63.dll') {
        if (-not (Test-Path (Join-Path $Dir $f))) { throw "$what`: $f is not in $Dir" }
    }
    $line = (Get-Content (Join-Path $Dir 'Lucent-VERSION.txt'))[0]
    if ($line -ne "Lucent $Version") { throw "$what`: the version record says '$line'" }
    foreach ($n in 'veyra_qml_ui.exe', 'veyra_update_worker.exe') { if (Test-Path (Join-Path $Dir $n)) { throw "$what`: $n was left in the install" } }
    # The licensing rule of the zip's installer holds for Setup too: NVIDIA's files only as NVIDIA signs them
    # (unless the experimental extras were asked for: then those files, and only those).
    $bad = Get-ChildItem $Dir -Recurse -File -Include *.dll, *.exe | Where-Object { $_.VersionInfo.CompanyName -match 'NVIDIA' } |
        Where-Object { $script:allowed -notcontains $_.FullName.Substring($Dir.Length).TrimStart('\').ToLowerInvariant() } |
        Where-Object { $sig = Get-AuthenticodeSignature $_.FullName; -not ($sig.Status -eq 'Valid' -and $sig.SignerCertificate.Subject -match 'NVIDIA') }
    if ($bad) { $bad | ForEach-Object { Write-Host "::error::not an NVIDIA-signed original: $($_.FullName)" }; throw "$what`: modified NVIDIA files were installed" }
    foreach ($link in $menu, $desktop) {
        if (-not (Test-Path $link)) { throw "$what`: no shortcut $link" }
        $target = (New-Object -ComObject WScript.Shell).CreateShortcut($link).TargetPath
        if ($target -ne (Join-Path $Dir 'Lucent.exe')) { throw "$what`: $link points to $target" }
    }
    $entry = Get-ChildItem $uninstallKeys | ForEach-Object { Get-ItemProperty $_.PSPath } | Where-Object { $_.DisplayName -eq $title }
    if (@($entry).Count -ne 1) { throw "$what`: $(@($entry).Count) uninstall entries named $title" }
    if ($entry.DisplayVersion -ne $Version) { throw "$what`: the uninstall entry says version $($entry.DisplayVersion)" }
    return $entry
}

$script:allowed = @()
$marker = Join-Path $Dir 'reshade\Lucent-ReShade-on.txt'
$tasks = if ($ReShade) { 'desktopicon,reshade' } else { 'desktopicon' }
Invoke-Setup 'install' @("/DIR=""$Dir""", "/GPU=$Gpu", '/NVIDIANR=0', "/TASKS=$tasks")
$entry = Assert-Installed 'install'
Write-Host "Installed: $Dir, shortcuts and the uninstall entry ($($entry.PSChildName))"
if ($ReShade) {
    foreach ($f in 'ReShade64.dll', 'ReShade-LICENSE.md', 'ReShade.default.ini', 'LucentPreset.default.ini', 'Shaders\LucentSharpen.fx') {
        if (-not (Test-Path (Join-Path $Dir "reshade\$f"))) { throw "ReShade: reshade\$f is not installed" }
    }
    if (-not (Test-Path $marker)) { throw 'ReShade was ticked, but its switch file is not there' }
    Write-Host 'ReShade: installed and switched on'
}

# Running Setup again over the install (how a person updates with a newer Setup): the runtime package from the
# first run is reused, the folder is accepted as Lucent's own, and the settings folder stays.
$settings = Join-Path $Dir 'runtime_local\user-data-2.0.0'
New-Item -ItemType Directory -Force $settings | Out-Null
Set-Content (Join-Path $settings 'ci-settings.txt') 'kept'
Invoke-Setup 'reinstall' @("/GPU=$Gpu", '/NVIDIANR=0', '/TASKS=desktopicon')
Assert-Installed 'reinstall' | Out-Null
if ((Get-Content (Join-Path $settings 'ci-settings.txt') -Raw) -notmatch 'kept') { throw 'running Setup again replaced the settings' }
if ($ReShade -and (Test-Path $marker)) { throw 'ReShade was left unticked the second time, but it is still switched on' }
Write-Host 'Ran again over the install: same folder, settings kept'

# The experimental extras: by default (no /NVIDIANR) exactly the pinned files arrive, quietly (from Veyra's release, by
# byte range); with /NVIDIANR=0 they are taken out again.
if ($ExtrasManifest) {
    $extras = @((Get-Content $ExtrasManifest -Raw | ConvertFrom-Json).$Gpu.files)
    if (-not $extras.Count) { throw "$ExtrasManifest lists no extras for $Gpu" }
    $script:allowed = @($extras | ForEach-Object { $_.rel.ToLowerInvariant() })
    $sw = [Diagnostics.Stopwatch]::StartNew()
    Invoke-Setup 'extras' @("/GPU=$Gpu", '/TASKS=desktopicon')
    Assert-Installed 'extras' | Out-Null
    foreach ($f in $extras) {
        $path = Join-Path $Dir $f.rel
        if (-not (Test-Path $path)) { throw "extras: $($f.rel) was not installed" }
        if ((Get-FileHash $path -Algorithm SHA256).Hash -ne $f.sha256) { throw "extras: $($f.rel) is not the pinned file" }
    }
    $mb = [Math]::Round((($extras | Measure-Object -Property csize -Sum).Sum) / 1MB, 1)
    Write-Host "Experimental extras: $($extras.Count) files ($mb MB fetched) installed and checked in $([int]$sw.Elapsed.TotalSeconds) s"
    $report = Join-Path $LogDir 'extras-installer.log'
    if ((Test-Path $report) -and (Select-String -Path $report -Pattern 'whole package instead' -Quiet)) { Write-Host '::warning::the extras came from the whole package, not by byte range' }
    $script:allowed = @()
    Invoke-Setup 'no-extras' @("/GPU=$Gpu", '/NVIDIANR=0', '/TASKS=desktopicon')
    Assert-Installed 'no-extras' | Out-Null
    foreach ($f in $extras) { if (Test-Path (Join-Path $Dir $f.rel)) { throw "no-extras: $($f.rel) was left in the install" } }
    Write-Host 'With /NVIDIANR=0: the extras were taken out'
}

# A folder with other files in it is refused (uninstall removes Lucent's folder).
$other = "$Dir-other"
New-Item -ItemType Directory -Force $other | Out-Null
Set-Content (Join-Path $other 'someone-elses-file.txt') 'not Lucent'
$log = Join-Path $LogDir 'refused.log'
$p = Start-Process -FilePath $Setup -ArgumentList "/VERYSILENT /SUPPRESSMSGBOXES /NORESTART /LOG=""$log"" /DIR=""$other"" /GPU=$Gpu" -Wait -PassThru
if ($p.ExitCode -eq 0) { throw 'Setup installed into a folder that has other files in it' }
if (@(Get-ChildItem $other).Count -ne 1) { throw 'Setup wrote into a folder that has other files in it' }
Remove-Item $other -Recurse -Force
Write-Host "A folder with other files is refused (exit $($p.ExitCode))"

# Uninstall: the folder, the shortcuts, the uninstall entry and the kept download all go.
$p = Start-Process -FilePath (Join-Path $Dir 'unins000.exe') -ArgumentList "/VERYSILENT /SUPPRESSMSGBOXES /NORESTART /LOG=""$(Join-Path $LogDir 'uninstall.log')""" -Wait -PassThru
if ($p.ExitCode -ne 0) { throw "uninstall exit code $($p.ExitCode)" }
# The uninstaller finishes from a copy of itself in the temporary folder: wait for it (at most two minutes).
function Get-Leftovers {
    $left = @()
    if (Test-Path $Dir) { $left += $Dir }
    foreach ($link in $menu, $desktop) { if (Test-Path $link) { $left += $link } }
    if (Get-ChildItem $uninstallKeys | ForEach-Object { Get-ItemProperty $_.PSPath } | Where-Object { $_.DisplayName -eq $title }) { $left += 'the uninstall entry' }
    if (Test-Path (Join-Path $env:TEMP 'Lucent-download')) { $left += 'the downloaded runtime package' }
    return $left
}
for ($i = 0; $i -lt 120 -and @(Get-Leftovers).Count; $i++) { Start-Sleep -Seconds 1 }
$left = @(Get-Leftovers)
if ($left.Count) {
    if (Test-Path $Dir) { Get-ChildItem $Dir -Recurse | Select-Object -First 40 | Out-Host }
    throw "the uninstall left: $($left -join ', ')"
}
Write-Host 'Uninstalled: folder, shortcuts, uninstall entry and download removed'
