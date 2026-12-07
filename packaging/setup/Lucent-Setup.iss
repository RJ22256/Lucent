; SPDX-License-Identifier: GPL-3.0-or-later
; Lucent-Setup.exe: the Windows setup wizard around the release zip's own installer (Install-Lucent.ps1).
;
; Built by packaging/setup/build-setup.ps1 with Inno Setup 6.7.1 (build-windows.yml and setup-check.yml).
; Nothing of NVIDIA's, AMD's or Veyra's runtime is inside this file. Setup downloads Veyra's official runtime
; package (about 750 MB, NVIDIA or AMD) from Veyra's own GitHub release, as Install-Lucent.ps1 does. Its SHA-256 is
; pinned here when the release is built, and Setup checks it. Setup puts it where Install-Lucent.ps1 looks for a
; download from earlier, then runs that script to install Lucent. The script is the same one the zip and in-app
; updates use. Per user, no administrator rights, like the script.
;
; Command line (also for silent installs): /GPU=NVIDIA|AMD  /NVIDIANR=1|0 (the experimental extras, see below).

#ifndef AppVersion
  #define AppVersion "0.0.0-dev"
#endif
#ifndef Payload
  #error Payload must name the unpacked release folder (the one with Install-Lucent.ps1 and Lucent-files)
#endif
#ifndef UpstreamRepo
  #define UpstreamRepo "Likely7/Veyra-NRVideo"
#endif
#ifndef UpstreamTag
  #error UpstreamTag must name Veyra's runtime release (for example v2.2.1)
#endif
#ifndef ShaNvidia
  #error ShaNvidia must be the pinned SHA-256 of the NVIDIA runtime package
#endif
#ifndef ShaAmd
  #error ShaAmd must be the pinned SHA-256 of the AMD runtime package
#endif
#ifndef SourceRepo
  #define SourceRepo "RJ22256/Lucent"
#endif
#ifndef OutputDir
  #define OutputDir "..\..\dist"
#endif

; A test build (a version that is not X.Y.Z) is its own program: its own folder, shortcuts and uninstall entry,
; the way Install-Lucent.ps1 keeps a test build away from the Lucent that is installed.
#if Pos("-", AppVersion) > 0
  #define NumericVersion Copy(AppVersion, 1, Pos("-", AppVersion) - 1)
  #define AppTitle "Lucent test"
  #define DirName "Lucent-test"
  #define AppIdValue "{{5B0E9C3A-7A51-4C8E-9F0D-3E6B2A8C41D7}"
#else
  #define NumericVersion AppVersion
  #define AppTitle "Lucent"
  #define DirName "Lucent"
  #define AppIdValue "{{2F6C1D84-93B7-4E0A-A5C2-8D17E4B9F360}"
#endif
#define RuntimeVersion Copy(UpstreamTag, 2, Len(UpstreamTag) - 1)
; ReShade is in the package when build-windows.yml built it (packaging/make-release.ps1 -ReShadeDir).
#if FileExists(Payload + "\Lucent-files\reshade\ReShade64.dll")
  #define WithReShade 1
#else
  #define WithReShade 0
#endif

[Setup]
AppId={#AppIdValue}
AppName={#AppTitle}
AppVersion={#AppVersion}
AppVerName={#AppTitle} {#AppVersion}
AppPublisher=RJ22256
AppPublisherURL=https://github.com/{#SourceRepo}
AppSupportURL=https://github.com/{#SourceRepo}/issues
AppUpdatesURL=https://github.com/{#SourceRepo}/releases
AppCopyright=GPL-3.0. A modified version of PushFPS by DosukaSOL, itself a modified version of Veyra by Likely7.
VersionInfoVersion={#NumericVersion}
VersionInfoDescription={#AppTitle} Setup
VersionInfoProductName={#AppTitle}
DefaultDirName={localappdata}\Programs\{#DirName}
UsePreviousAppDir=yes
DirExistsWarning=no
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0
WizardStyle=modern dark windows11 includetitlebar
WizardBackColor=#0B1426
WizardBackColorDynamicDark=#0B1426
WizardImageFile=wizard-large.png
WizardSmallImageFile=wizard-small.png
SetupIconFile=..\..\assets\veyra.ico
UninstallDisplayIcon={app}\Lucent.exe
UninstallDisplayName={#AppTitle}
LicenseFile=..\..\LICENSE
OutputDir={#OutputDir}
OutputBaseFilename=Lucent-Setup-{#AppVersion}
Compression=lzma2/max
SolidCompression=yes
CloseApplications=no
RestartApplications=no
ShowLanguageDialog=no
SetupLogging=yes

[Languages]
Name: "en"; MessagesFile: "compiler:Default.isl"

[Messages]
WelcomeLabel2=This installs [name/ver]: a capture card viewer with NVIDIA frame generation and NVIDIA NR, set up for an RTX 4070 SUPER, an i7-12700KF and a 144 Hz monitor.%n%nSetup downloads Veyra's official runtime package (about 750 MB) from Veyra's GitHub release and checks it before installing. No administrator rights are needed.

[Tasks]
Name: "desktopicon"; Description: "Create a &desktop shortcut"; GroupDescription: "Shortcuts:"
#if WithReShade
Name: "reshade"; Description: "Switch &ReShade on: effects for the game picture (End opens its overlay). You can switch it off in Lucent's Settings."; GroupDescription: "ReShade:"
#endif

[Files]
; The release zip's contents. Install-Lucent.ps1 copies Lucent-files into the folder; this copy is deleted after.
Source: "{#Payload}\*"; DestDir: "{tmp}\payload"; Flags: ignoreversion recursesubdirs createallsubdirs deleteafterinstall

[Icons]
Name: "{userprograms}\{#AppTitle}"; Filename: "{app}\Lucent.exe"; WorkingDir: "{app}"; Comment: "Capture card viewer with NVIDIA frame generation and NVIDIA NR"
Name: "{userdesktop}\{#AppTitle}"; Filename: "{app}\Lucent.exe"; WorkingDir: "{app}"; Comment: "Capture card viewer with NVIDIA frame generation and NVIDIA NR"; Tasks: desktopicon

[Run]
Filename: "{app}\Lucent.exe"; Description: "Start {#AppTitle}"; WorkingDir: "{app}"; Flags: postinstall nowait skipifsilent; Check: LucentInstalled

[Code]
const
  RuntimeAssetPrefix = 'Veyra-{#RuntimeVersion}-';
  RuntimeAssetSuffix = '-win64-portable.zip';
  RuntimeBaseUrl = 'https://github.com/{#UpstreamRepo}/releases/download/{#UpstreamTag}/';
  ShaNvidia = '{#ShaNvidia}';
  ShaAmd = '{#ShaAmd}';
  FailedExitCode = 10;

var
  GpuPage: TInputOptionWizardPage;
  ExtrasPage: TInputOptionWizardPage;
  DownloadPage: TDownloadWizardPage;
  InstallFailed: Boolean;
  FailureText: String;

{ ---- the graphics card, the runtime package and where Install-Lucent.ps1 looks for it ---- }

function DetectNvidia(): Boolean;
var
  Locator, Service, Items, Item: Variant;
  I, Count: Integer;
  CardName: String;
begin
  { No answer (WMI unavailable) counts as NVIDIA: Lucent is set up for an RTX card. }
  Result := True;
  try
    Locator := CreateOleObject('WbemScripting.SWbemLocator');
    Service := Locator.ConnectServer('.', 'root\CIMV2');
    Items := Service.ExecQuery('SELECT Name FROM Win32_VideoController');
    Count := Items.Count;
    if Count > 0 then begin
      Result := False;
      for I := 0 to Count - 1 do begin
        Item := Items.ItemIndex(I);
        CardName := '';
        try
          CardName := Item.Name;
        except
        end;
        Log('Graphics card: ' + CardName);
        if Pos('NVIDIA', Uppercase(CardName)) > 0 then Result := True;
      end;
    end;
  except
    Log('Could not list the graphics cards: ' + GetExceptionMessage);
  end;
end;

function GpuName(): String;
begin
  if GpuPage.SelectedValueIndex = 1 then Result := 'AMD' else Result := 'NVIDIA';
end;

function WantExtras(): Boolean;
begin
  Result := (GpuName() = 'NVIDIA') and ExtrasPage.Values[0];
end;

function RuntimeAsset(): String;
begin
  Result := RuntimeAssetPrefix + GpuName() + RuntimeAssetSuffix;
end;

function RuntimeSha(): String;
begin
  if GpuName() = 'AMD' then Result := Lowercase(ShaAmd) else Result := Lowercase(ShaNvidia);
end;

function CacheDir(): String;
begin
  Result := AddBackslash(GetEnv('TEMP')) + 'Lucent-download';
end;

function CachedRuntime(): String;
begin
  Result := AddBackslash(CacheDir()) + RuntimeAsset();
end;

function RuntimeIsCached(): Boolean;
begin
  Result := FileExists(CachedRuntime()) and (Lowercase(GetSHA256OfFile(CachedRuntime())) = RuntimeSha());
end;

function SetupLogFile(): String;
begin
  Result := AddBackslash(GetEnv('TEMP')) + 'Lucent-setup.log';
end;

{ ---- Lucent running from the folder, and which folders Setup may use ---- }

function LucentRunningIn(Dir: String): Boolean;
var
  Locator, Service, Items, Item: Variant;
  I, Count: Integer;
  Root, ExePath: String;
begin
  Result := False;
  Root := Lowercase(AddBackslash(Dir));
  try
    Locator := CreateOleObject('WbemScripting.SWbemLocator');
    Service := Locator.ConnectServer('.', 'root\CIMV2');
    Items := Service.ExecQuery('SELECT ExecutablePath FROM Win32_Process WHERE Name = ''Lucent.exe''');
    Count := Items.Count;
    for I := 0 to Count - 1 do begin
      Item := Items.ItemIndex(I);
      ExePath := '';
      try
        ExePath := Item.ExecutablePath;
      except
      end;
      ExePath := Lowercase(ExePath);
      if (ExePath <> '') and (Pos(Root, ExePath) = 1) then Result := True;
    end;
  except
    Log('Could not list the running programs: ' + GetExceptionMessage);
  end;
end;

function IsLucentFolder(Dir: String): Boolean;
begin
  Result := FileExists(AddBackslash(Dir) + 'Lucent.exe') or FileExists(AddBackslash(Dir) + 'Lucent-VERSION.txt');
end;

function IsEmptyFolder(Dir: String): Boolean;
var
  F: TFindRec;
begin
  Result := True;
  if FindFirst(AddBackslash(Dir) + '*', F) then begin
    try
      repeat
        if (F.Name <> '.') and (F.Name <> '..') then Result := False;
      until (not Result) or (not FindNext(F));
    finally
      FindClose(F);
    end;
  end;
end;

function LucentInstalled(): Boolean;
begin
  Result := (not InstallFailed) and FileExists(ExpandConstant('{app}\Lucent.exe'));
end;

{ ---- wizard pages ---- }

function OnDownloadProgress(const Url, FileName: String; const Progress, ProgressMax: Int64): Boolean;
begin
  if Progress = ProgressMax then Log('Downloaded ' + FileName);
  Result := True;
end;

procedure InitializeWizard();
var
  Nvidia: Boolean;
  Param: String;
begin
  GpuPage := CreateInputOptionPage(wpSelectDir,
    'Graphics card',
    'Which runtime package should Setup download?',
    'Lucent runs on Veyra''s official runtime package: Qt, FFmpeg and the graphics vendor''s runtimes. ' +
    'Setup downloads the package for your graphics card from Veyra''s GitHub release (about 750 MB) and checks its SHA-256.',
    True, False);
  GpuPage.Add('NVIDIA GeForce RTX: NVIDIA VFG and DLSS frame generation, NVIDIA NR, RTX Video');
  GpuPage.Add('AMD Radeon or Intel Arc: FSR and XeSS frame generation');

  ExtrasPage := CreateInputOptionPage(GpuPage.ID,
    'NVIDIA NR on RTX 40 cards',
    'An experimental extra, installed only if you choose it.',
    'NVIDIA NR (AI enhancement) on GeForce RTX 40 cards such as the RTX 4070 SUPER needs a community build of ' +
    'NVIDIA''s NR runtime from Veyra''s package: NVIDIA''s own NR runtime runs on RTX 50 cards only. That build is ' +
    'not an NVIDIA-signed original, so it is outside the terms NVIDIA licenses its runtimes under, and Setup leaves ' +
    'it out unless you tick the box. Frame generation (NVIDIA VFG) and everything else works without it.' + #13#10#13#10 +
    'You can change this later by running Setup again.',
    False, False);
  ExtrasPage.Add('Install the experimental extras (NVIDIA NR on RTX 20, 30 and 40 cards)');

  { Defaults: the answer given last time; else the card found in this PC. The command line wins. }
  Nvidia := GetPreviousData('Gpu', '') <> 'AMD';
  if GetPreviousData('Gpu', '') = '' then Nvidia := DetectNvidia();
  Param := Uppercase(ExpandConstant('{param:GPU|}'));
  if Param = 'AMD' then Nvidia := False else if Param = 'NVIDIA' then Nvidia := True;
  if Nvidia then GpuPage.SelectedValueIndex := 0 else GpuPage.SelectedValueIndex := 1;

  ExtrasPage.Values[0] := GetPreviousData('NvidiaNr', '0') = '1';
  Param := ExpandConstant('{param:NVIDIANR|}');
  if Param = '1' then ExtrasPage.Values[0] := True else if Param = '0' then ExtrasPage.Values[0] := False;

  DownloadPage := CreateDownloadPage('Downloading the runtime package',
    'Setup is downloading Veyra''s official runtime package and checking its SHA-256.', @OnDownloadProgress);
end;

procedure RegisterPreviousData(PreviousDataKey: Integer);
begin
  SetPreviousData(PreviousDataKey, 'Gpu', GpuName());
  if WantExtras() then SetPreviousData(PreviousDataKey, 'NvidiaNr', '1') else SetPreviousData(PreviousDataKey, 'NvidiaNr', '0');
end;

function ShouldSkipPage(PageID: Integer): Boolean;
begin
  Result := (PageID = ExtrasPage.ID) and (GpuName() <> 'NVIDIA');
end;

function UpdateReadyMemo(Space, NewLine, MemoUserInfoInfo, MemoDirInfo, MemoTypeInfo, MemoComponentsInfo, MemoGroupInfo, MemoTasksInfo: String): String;
var
  S: String;
begin
  S := MemoDirInfo + NewLine + NewLine;
  S := S + 'Runtime package:' + NewLine + Space + RuntimeAsset();
  if RuntimeIsCached() then S := S + ' (downloaded earlier)' else S := S + ' (about 750 MB to download)';
  S := S + NewLine + Space + 'from https://github.com/{#UpstreamRepo}/releases/tag/{#UpstreamTag}' + NewLine + NewLine;
  if GpuName() = 'NVIDIA' then begin
    S := S + 'Experimental extras (NVIDIA NR on RTX 40):' + NewLine + Space;
    if WantExtras() then S := S + 'install' else S := S + 'leave out';
    S := S + NewLine + NewLine;
  end;
  if MemoTasksInfo <> '' then S := S + MemoTasksInfo;
  Result := S;
end;

{ Uninstall removes Lucent's folder, so it has to be Lucent's own: new, empty, or a Lucent already. Asked on the
  folder page and again before installing: the folder page is skipped when Lucent is installed already, and a
  silent install names its folder on the command line (/DIR=). }
function FolderIsUsable(): Boolean;
var
  Dir: String;
begin
  Dir := WizardDirValue();
  Result := not (DirExists(Dir) and (not IsEmptyFolder(Dir)) and (not IsLucentFolder(Dir)));
  if not Result then begin
    Log('Refused folder with other files in it: ' + Dir);
    SuppressibleMsgBox('This folder already has other files in it. Choose a new or empty folder for Lucent ' +
      '(uninstalling Lucent removes its folder).', mbError, MB_OK, IDOK);
  end;
end;

function NextButtonClick(CurPageID: Integer): Boolean;
var
  Downloaded: String;
begin
  Result := True;
  if CurPageID = wpSelectDir then begin
    Result := FolderIsUsable();
  end else if CurPageID = wpReady then begin
    if not FolderIsUsable() then begin
      Result := False;
      Exit;
    end;
    if LucentRunningIn(WizardDirValue()) then begin
      SuppressibleMsgBox('Lucent is running from this folder. Close it, then click Install again.', mbError, MB_OK, IDOK);
      Result := False;
      Exit;
    end;
    if RuntimeIsCached() then begin
      Log('Runtime package already downloaded: ' + CachedRuntime());
      Exit;
    end;
    DownloadPage.Clear;
    DownloadPage.Add(RuntimeBaseUrl + RuntimeAsset(), RuntimeAsset(), RuntimeSha());
    DownloadPage.Show;
    try
      try
        DownloadPage.Download;
        { Where Install-Lucent.ps1 looks for a download from earlier (it checks the SHA-256 again). }
        Downloaded := ExpandConstant('{tmp}\') + RuntimeAsset();
        ForceDirectories(CacheDir());
        DeleteFile(CachedRuntime());
        if not RenameFile(Downloaded, CachedRuntime()) then
          if not FileCopy(Downloaded, CachedRuntime(), False) then
            RaiseException('Could not save the download to ' + CachedRuntime());
      except
        if DownloadPage.AbortedByUser then
          Log('Download cancelled.')
        else
          SuppressibleMsgBox('The runtime package could not be downloaded: ' + GetExceptionMessage + #13#10#13#10 +
            'Check your internet connection and click Install again.', mbCriticalError, MB_OK, IDOK);
        Result := False;
      end;
    finally
      DownloadPage.Hide;
    end;
  end;
end;

{ ---- installing: Install-Lucent.ps1, the same installer as the zip's ---- }

function LogTail(Lines: Integer): String;
var
  All: TArrayOfString;
  I, First: Integer;
begin
  Result := '';
  if LoadStringsFromFile(SetupLogFile(), All) then begin
    First := GetArrayLength(All) - Lines;
    if First < 0 then First := 0;
    for I := First to GetArrayLength(All) - 1 do
      if Trim(All[I]) <> '' then Result := Result + Trim(All[I]) + #13#10;
  end;
end;

procedure RunInstaller();
var
  PowerShell, Script, Params, Extras: String;
  Code: Integer;
begin
  PowerShell := ExpandConstant('{sys}\WindowsPowerShell\v1.0\powershell.exe');
  Script := ExpandConstant('{tmp}\payload\Install-Lucent.ps1');
  if WantExtras() then Extras := 'Yes' else Extras := 'No';
  { cmd: the script's window is hidden, its input is empty (so it never waits for an answer) and what it says
    goes to %TEMP%\Lucent-setup.log. }
  Params := '/S /C ""' + PowerShell + '" -NoProfile -ExecutionPolicy Bypass -File "' + Script + '"' +
    ' -Gpu ' + GpuName() + ' -InstallDir "' + ExpandConstant('{app}') + '" -NoShortcuts -NoLaunch' +
    ' -ExperimentalExtras ' + Extras + ' -Native No < NUL > "' + SetupLogFile() + '" 2>&1"';
  Log('Running: ' + Params);
  WizardForm.StatusLabel.Caption := 'Installing Lucent on Veyra''s runtime package (unpacking about 750 MB)...';
  WizardForm.FilenameLabel.Caption := '';
  WizardForm.ProgressGauge.Style := npbstMarquee;
  try
    if not Exec(ExpandConstant('{cmd}'), Params, '', SW_HIDE, ewWaitUntilTerminated, Code) then begin
      InstallFailed := True;
      FailureText := 'PowerShell could not be started: ' + SysErrorMessage(Code);
    end else if Code <> 0 then begin
      InstallFailed := True;
      FailureText := 'The installer stopped (exit code ' + IntToStr(Code) + '):' + #13#10#13#10 + LogTail(8);
    end else if not FileExists(ExpandConstant('{app}\Lucent.exe')) then begin
      InstallFailed := True;
      FailureText := 'Lucent.exe is not in the folder after the install:' + #13#10#13#10 + LogTail(8);
    end;
  finally
    WizardForm.ProgressGauge.Style := npbstNormal;
  end;
  Log(LogTail(40));
  if InstallFailed then begin
    Log('Install failed: ' + FailureText);
    SuppressibleMsgBox(FailureText + #13#10 + 'The whole report is in ' + SetupLogFile() + '. Run Setup again to retry.',
      mbCriticalError, MB_OK, IDOK);
  end;
end;

{ ReShade's switch is a file in Lucent's reshade folder (include/veyra/LucentReShade.h), the same one Lucent's
  Settings make and remove. }
procedure ApplyReShadeChoice();
var
  Marker: String;
begin
#if WithReShade
  Marker := ExpandConstant('{app}\reshade\Lucent-ReShade-on.txt');
  if WizardIsTaskSelected('reshade') then begin
    if not FileExists(Marker) then
      SaveStringToFile(Marker, 'ReShade is switched on for Lucent (Settings, Control Center or Setup). Delete this file to switch it off.' + #13#10, False);
    Log('ReShade: on');
  end else begin
    DeleteFile(Marker);
    Log('ReShade: off');
  end;
#endif
end;

procedure CurStepChanged(CurStep: TSetupStep);
begin
  if CurStep = ssPostInstall then begin
    RunInstaller();
    if not InstallFailed then ApplyReShadeChoice();
  end;
end;

procedure CurPageChanged(CurPageID: Integer);
begin
  if (CurPageID = wpFinished) and InstallFailed then begin
    WizardForm.FinishedHeadingLabel.Caption := 'Lucent was not installed';
    WizardForm.FinishedLabel.Caption := 'The installer stopped before Lucent was in place. The report is in ' +
      SetupLogFile() + '. Run Setup again to retry.';
  end;
end;

function GetCustomSetupExitCode(): Integer;
begin
  if InstallFailed then Result := FailedExitCode else Result := 0;
end;

{ ---- uninstalling: Lucent's folder (with its settings) and the download Setup kept ---- }

function InitializeUninstall(): Boolean;
begin
  Result := True;
  if LucentRunningIn(ExpandConstant('{app}')) then begin
    SuppressibleMsgBox('Lucent is running. Close it, then uninstall again.', mbError, MB_OK, IDOK);
    Result := False;
  end;
end;

procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
var
  Dir: String;
begin
  if CurUninstallStep = usPostUninstall then begin
    Dir := ExpandConstant('{app}');
    { Only a folder that is Lucent's: Setup made sure of that when it installed. }
    if DirExists(Dir) and IsLucentFolder(Dir) then begin
      DelTree(Dir, True, True, True);
      if FileExists(AddBackslash(Dir) + 'Lucent.exe') or DirExists(AddBackslash(Dir) + 'virtualcam') then
        SuppressibleMsgBox('Not everything in ' + Dir + ' could be removed: a file is in use (if the virtual camera was ' +
          'switched on, programs that list cameras have it loaded). Close them and delete the folder.', mbInformation, MB_OK, IDOK);
    end;
    DelTree(AddBackslash(GetEnv('TEMP')) + 'Lucent-download', True, True, True);
  end;
end;
