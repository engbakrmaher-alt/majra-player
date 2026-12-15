; Universal Player - Windows installer (Inno Setup 6)
#define AppName "Universal Player"
#define AppExe "universal_player.exe"
#define AppVersion GetEnv("APP_VERSION")
#if AppVersion == ""
  #define AppVersion "1.0.0"
#endif

[Setup]
AppId={{8F2C5B1E-4C7A-4E59-9C1B-6B7A2D3E9F10}
AppName={#AppName}
AppVersion={#AppVersion}
AppPublisher=engbakrmaher
DefaultDirName={autopf}\UniversalPlayer
DefaultGroupName={#AppName}
DisableProgramGroupPage=yes
OutputDir=..\dist
OutputBaseFilename=UniversalPlayer-Windows-Setup
Compression=lzma2/max
SolidCompression=yes
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
ChangesAssociations=yes
PrivilegesRequiredOverridesAllowed=dialog
UninstallDisplayIcon={app}\{#AppExe}
WizardStyle=modern

[Languages]
#if FileExists(AddBackslash(CompilerPath) + "Languages\Arabic.isl")
Name: "arabic"; MessagesFile: "compiler:Languages\Arabic.isl"
#endif
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"

[Files]
Source: "..\build\windows\x64\runner\Release\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{autoprograms}\{#AppName}"; Filename: "{app}\{#AppExe}"
Name: "{autodesktop}\{#AppName}"; Filename: "{app}\{#AppExe}"; Tasks: desktopicon

[Registry]
Root: HKA; Subkey: "Software\Classes\UniversalPlayer.Media"; ValueType: string; ValueData: "Media file"; Flags: uninsdeletekey
Root: HKA; Subkey: "Software\Classes\UniversalPlayer.Media\DefaultIcon"; ValueType: string; ValueData: "{app}\{#AppExe},0"
Root: HKA; Subkey: "Software\Classes\UniversalPlayer.Media\shell\open\command"; ValueType: string; ValueData: """{app}\{#AppExe}"" ""%1"""
Root: HKA; Subkey: "Software\UniversalPlayer"; Flags: uninsdeletekey
Root: HKA; Subkey: "Software\UniversalPlayer\Capabilities"; ValueType: string; ValueName: "ApplicationName"; ValueData: "{#AppName}"
Root: HKA; Subkey: "Software\UniversalPlayer\Capabilities"; ValueType: string; ValueName: "ApplicationDescription"; ValueData: "Universal media player"
Root: HKA; Subkey: "Software\RegisteredApplications"; ValueType: string; ValueName: "UniversalPlayer"; ValueData: "Software\UniversalPlayer\Capabilities"; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\UniversalPlayer\Capabilities\FileAssociations"; ValueType: string; ValueName: ".mp3"; ValueData: "UniversalPlayer.Media"
Root: HKA; Subkey: "Software\UniversalPlayer\Capabilities\FileAssociations"; ValueType: string; ValueName: ".mp4"; ValueData: "UniversalPlayer.Media"
Root: HKA; Subkey: "Software\UniversalPlayer\Capabilities\FileAssociations"; ValueType: string; ValueName: ".mkv"; ValueData: "UniversalPlayer.Media"
Root: HKA; Subkey: "Software\UniversalPlayer\Capabilities\FileAssociations"; ValueType: string; ValueName: ".avi"; ValueData: "UniversalPlayer.Media"
Root: HKA; Subkey: "Software\UniversalPlayer\Capabilities\FileAssociations"; ValueType: string; ValueName: ".wmv"; ValueData: "UniversalPlayer.Media"
Root: HKA; Subkey: "Software\UniversalPlayer\Capabilities\FileAssociations"; ValueType: string; ValueName: ".mov"; ValueData: "UniversalPlayer.Media"
Root: HKA; Subkey: "Software\UniversalPlayer\Capabilities\FileAssociations"; ValueType: string; ValueName: ".flv"; ValueData: "UniversalPlayer.Media"
Root: HKA; Subkey: "Software\UniversalPlayer\Capabilities\FileAssociations"; ValueType: string; ValueName: ".webm"; ValueData: "UniversalPlayer.Media"
Root: HKA; Subkey: "Software\UniversalPlayer\Capabilities\FileAssociations"; ValueType: string; ValueName: ".m4a"; ValueData: "UniversalPlayer.Media"
Root: HKA; Subkey: "Software\UniversalPlayer\Capabilities\FileAssociations"; ValueType: string; ValueName: ".m4v"; ValueData: "UniversalPlayer.Media"
Root: HKA; Subkey: "Software\UniversalPlayer\Capabilities\FileAssociations"; ValueType: string; ValueName: ".aac"; ValueData: "UniversalPlayer.Media"
Root: HKA; Subkey: "Software\UniversalPlayer\Capabilities\FileAssociations"; ValueType: string; ValueName: ".wav"; ValueData: "UniversalPlayer.Media"
Root: HKA; Subkey: "Software\UniversalPlayer\Capabilities\FileAssociations"; ValueType: string; ValueName: ".flac"; ValueData: "UniversalPlayer.Media"
Root: HKA; Subkey: "Software\UniversalPlayer\Capabilities\FileAssociations"; ValueType: string; ValueName: ".ogg"; ValueData: "UniversalPlayer.Media"
Root: HKA; Subkey: "Software\UniversalPlayer\Capabilities\FileAssociations"; ValueType: string; ValueName: ".opus"; ValueData: "UniversalPlayer.Media"
Root: HKA; Subkey: "Software\UniversalPlayer\Capabilities\FileAssociations"; ValueType: string; ValueName: ".wma"; ValueData: "UniversalPlayer.Media"
Root: HKA; Subkey: "Software\UniversalPlayer\Capabilities\FileAssociations"; ValueType: string; ValueName: ".3gp"; ValueData: "UniversalPlayer.Media"
Root: HKA; Subkey: "Software\UniversalPlayer\Capabilities\FileAssociations"; ValueType: string; ValueName: ".ts"; ValueData: "UniversalPlayer.Media"
Root: HKA; Subkey: "Software\UniversalPlayer\Capabilities\FileAssociations"; ValueType: string; ValueName: ".m2ts"; ValueData: "UniversalPlayer.Media"
Root: HKA; Subkey: "Software\UniversalPlayer\Capabilities\FileAssociations"; ValueType: string; ValueName: ".mpg"; ValueData: "UniversalPlayer.Media"
Root: HKA; Subkey: "Software\UniversalPlayer\Capabilities\FileAssociations"; ValueType: string; ValueName: ".mpeg"; ValueData: "UniversalPlayer.Media"
Root: HKA; Subkey: "Software\UniversalPlayer\Capabilities\FileAssociations"; ValueType: string; ValueName: ".vob"; ValueData: "UniversalPlayer.Media"
Root: HKA; Subkey: "Software\UniversalPlayer\Capabilities\FileAssociations"; ValueType: string; ValueName: ".amr"; ValueData: "UniversalPlayer.Media"
Root: HKA; Subkey: "Software\UniversalPlayer\Capabilities\FileAssociations"; ValueType: string; ValueName: ".ape"; ValueData: "UniversalPlayer.Media"
Root: HKA; Subkey: "Software\UniversalPlayer\Capabilities\FileAssociations"; ValueType: string; ValueName: ".mka"; ValueData: "UniversalPlayer.Media"
Root: HKA; Subkey: "Software\UniversalPlayer\Capabilities\FileAssociations"; ValueType: string; ValueName: ".ac3"; ValueData: "UniversalPlayer.Media"
Root: HKA; Subkey: "Software\UniversalPlayer\Capabilities\FileAssociations"; ValueType: string; ValueName: ".asf"; ValueData: "UniversalPlayer.Media"
Root: HKA; Subkey: "Software\UniversalPlayer\Capabilities\FileAssociations"; ValueType: string; ValueName: ".rmvb"; ValueData: "UniversalPlayer.Media"
Root: HKA; Subkey: "Software\UniversalPlayer\Capabilities\FileAssociations"; ValueType: string; ValueName: ".divx"; ValueData: "UniversalPlayer.Media"
Root: HKA; Subkey: "Software\Classes\.mp3\OpenWithProgids"; ValueType: string; ValueName: "UniversalPlayer.Media"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\.mp4\OpenWithProgids"; ValueType: string; ValueName: "UniversalPlayer.Media"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\.mkv\OpenWithProgids"; ValueType: string; ValueName: "UniversalPlayer.Media"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\.avi\OpenWithProgids"; ValueType: string; ValueName: "UniversalPlayer.Media"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\.wmv\OpenWithProgids"; ValueType: string; ValueName: "UniversalPlayer.Media"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\.mov\OpenWithProgids"; ValueType: string; ValueName: "UniversalPlayer.Media"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\.flv\OpenWithProgids"; ValueType: string; ValueName: "UniversalPlayer.Media"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\.webm\OpenWithProgids"; ValueType: string; ValueName: "UniversalPlayer.Media"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\.m4a\OpenWithProgids"; ValueType: string; ValueName: "UniversalPlayer.Media"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\.m4v\OpenWithProgids"; ValueType: string; ValueName: "UniversalPlayer.Media"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\.aac\OpenWithProgids"; ValueType: string; ValueName: "UniversalPlayer.Media"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\.wav\OpenWithProgids"; ValueType: string; ValueName: "UniversalPlayer.Media"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\.flac\OpenWithProgids"; ValueType: string; ValueName: "UniversalPlayer.Media"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\.ogg\OpenWithProgids"; ValueType: string; ValueName: "UniversalPlayer.Media"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\.opus\OpenWithProgids"; ValueType: string; ValueName: "UniversalPlayer.Media"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\.wma\OpenWithProgids"; ValueType: string; ValueName: "UniversalPlayer.Media"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\.3gp\OpenWithProgids"; ValueType: string; ValueName: "UniversalPlayer.Media"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\.ts\OpenWithProgids"; ValueType: string; ValueName: "UniversalPlayer.Media"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\.m2ts\OpenWithProgids"; ValueType: string; ValueName: "UniversalPlayer.Media"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\.mpg\OpenWithProgids"; ValueType: string; ValueName: "UniversalPlayer.Media"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\.mpeg\OpenWithProgids"; ValueType: string; ValueName: "UniversalPlayer.Media"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\.vob\OpenWithProgids"; ValueType: string; ValueName: "UniversalPlayer.Media"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\.amr\OpenWithProgids"; ValueType: string; ValueName: "UniversalPlayer.Media"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\.ape\OpenWithProgids"; ValueType: string; ValueName: "UniversalPlayer.Media"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\.mka\OpenWithProgids"; ValueType: string; ValueName: "UniversalPlayer.Media"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\.ac3\OpenWithProgids"; ValueType: string; ValueName: "UniversalPlayer.Media"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\.asf\OpenWithProgids"; ValueType: string; ValueName: "UniversalPlayer.Media"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\.rmvb\OpenWithProgids"; ValueType: string; ValueName: "UniversalPlayer.Media"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\.divx\OpenWithProgids"; ValueType: string; ValueName: "UniversalPlayer.Media"; ValueData: ""; Flags: uninsdeletevalue

[Run]
Filename: "{app}\{#AppExe}"; Description: "{cm:LaunchProgram,{#AppName}}"; Flags: nowait postinstall skipifsilent
