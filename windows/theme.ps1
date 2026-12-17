# theme.ps1 - переключатель тем Windows: night | calm | mono | status
param([Parameter(Position = 0)][ValidateSet('night', 'calm', 'mono', 'status')][string]$Theme = 'status')

$ErrorActionPreference = 'Continue'
$Root = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)   # корень: ...\.saiko
$State = Join-Path $HOME '.config\saiko-theme'
$Current = if (Test-Path $State) { (Get-Content $State -Raw).Trim() } else { 'none' }
if ($Theme -eq 'status') { "current: $Current"; return }

$Utf8 = New-Object System.Text.UTF8Encoding($false)    # без BOM: YAML и JSON его не любят
function Edit-Text($path, $pattern, $replacement) {
    if (-not (Test-Path $path)) { return }
    $text = [IO.File]::ReadAllText($path)
    [IO.File]::WriteAllText($path, [regex]::Replace($text, $pattern, $replacement), $Utf8)
}

$Accent = @{ night = 'c4b5fd'; calm = 'e8b76a'; mono = 'd6d6d6' }   # акцент и рамка активного окна
$Other  = @{ night = '3b2f63'; calm = '24343a'; mono = '2a2a2a' }   # рамка остальных окон

# --- обои: один файл на все мониторы, режим Fill (на вертикальном обрежется по краям) ---
$wpSrc = Join-Path $Root "themes\$Theme\wallpaper.png"
if (Test-Path $wpSrc) {
    $dir = Join-Path $HOME 'Pictures\Wallpapers'
    New-Item -ItemType Directory -Force $dir | Out-Null
    $wp = Join-Path $dir "saiko-$Theme.png"
    Copy-Item $wpSrc $wp -Force
    Set-ItemProperty 'HKCU:\Control Panel\Desktop' -Name WallpaperStyle -Value '10'
    Set-ItemProperty 'HKCU:\Control Panel\Desktop' -Name TileWallpaper -Value '0'
    if (-not ('SaikoWall' -as [type])) {
        Add-Type -TypeDefinition @'
using System.Runtime.InteropServices;
public class SaikoWall {
    [DllImport("user32.dll", CharSet = CharSet.Unicode)]
    public static extern int SystemParametersInfo(int action, int param, string value, int flags);
}
'@
    }
    [void][SaikoWall]::SystemParametersInfo(20, 0, $wp, 3)   # SPI_SETDESKWALLPAPER, сохранить и разослать
}

# --- тёмный режим и акцент системы ---
$personalize = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize'
Set-ItemProperty $personalize -Name AppsUseLightTheme -Value 0 -Type DWord
Set-ItemProperty $personalize -Name SystemUsesLightTheme -Value 0 -Type DWord
$hex = $Accent[$Theme]
$r = [Convert]::ToInt32($hex.Substring(0, 2), 16); $g = [Convert]::ToInt32($hex.Substring(2, 2), 16); $b = [Convert]::ToInt32($hex.Substring(4, 2), 16)
$abgr = (0xFF -shl 24) -bor ($b -shl 16) -bor ($g -shl 8) -bor $r   # Windows хранит цвет как ABGR
Set-ItemProperty 'HKCU:\Software\Microsoft\Windows\DWM' -Name AccentColor -Value $abgr -Type DWord
$accentKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Accent'
if (-not (Test-Path $accentKey)) { New-Item $accentKey -Force | Out-Null }
foreach ($name in 'AccentColorMenu', 'StartColorMenu') { Set-ItemProperty $accentKey -Name $name -Value $abgr -Type DWord }

# --- YASB: стиль подхватывается сам (watch_stylesheet) ---
$yasbDir = Join-Path $HOME '.config\yasb'
$css = Join-Path $Root "windows\yasb\styles-$Theme.css"
if ((Test-Path $css) -and (Test-Path $yasbDir)) { Copy-Item $css (Join-Path $yasbDir 'styles.css') -Force }

# --- GlazeWM: цвета рамок окон ---
$gw = Join-Path $HOME '.glzr\glazewm\config.yaml'
Edit-Text $gw "color: '#[0-9a-fA-F]{6}' # saiko-focus" ("color: '#{0}' # saiko-focus" -f $Accent[$Theme])
Edit-Text $gw "color: '#[0-9a-fA-F]{6}' # saiko-other" ("color: '#{0}' # saiko-other" -f $Other[$Theme])
if ((Test-Path $gw) -and (Get-Command glazewm -ErrorAction SilentlyContinue)) { & glazewm command wm-reload-config 2>$null | Out-Null }

# --- Windows Terminal: фрагмент с цветами и профилем "saiko" (settings.json не трогаем) ---
$fragDir = Join-Path $env:LOCALAPPDATA 'Microsoft\Windows Terminal\Fragments\saiko'
$schemesFile = Join-Path $Root 'windows\terminal\schemes.json'
if (Test-Path $schemesFile) {
    New-Item -ItemType Directory -Force $fragDir | Out-Null
    $schemes = Get-Content $schemesFile -Raw -Encoding UTF8 | ConvertFrom-Json
    $fragment = [ordered]@{
        profiles = @(@{
            name = 'saiko'; guid = '{b2f4a6c8-5e1d-4c7a-9a3e-2d6f8b1c0a47}'
            commandline = 'powershell.exe'; colorScheme = "saiko-$Theme"
            font = @{ face = 'JetBrainsMono Nerd Font'; size = 12 }; padding = '14'
        })
        schemes = @($schemes)
    }
    [IO.File]::WriteAllText((Join-Path $fragDir 'saiko.json'), ($fragment | ConvertTo-Json -Depth 6), $Utf8)
}

# --- Starship ---
$sp = Join-Path $Root "windows\starship\starship-$Theme.toml"
if (Test-Path $sp) {
    New-Item -ItemType Directory -Force (Join-Path $HOME '.config') | Out-Null
    Copy-Item $sp (Join-Path $HOME '.config\starship.toml') -Force
}

New-Item -ItemType Directory -Force (Split-Path $State) | Out-Null
Set-Content $State $Theme
Write-Host "✦ theme: $Theme"
