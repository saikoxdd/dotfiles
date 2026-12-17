# apply.ps1 - накладывает оформление: обои для каждого монитора, тёмный режим и акцент, YASB, терминал, Starship.
# Запускается из install.ps1, можно запускать и руками: & "$HOME\.saiko\windows\apply.ps1"
$ErrorActionPreference = 'Continue'
$Root = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)   # ...\.saiko
$Utf8 = New-Object System.Text.UTF8Encoding($false)                             # без BOM: YAML и JSON его не любят

# --- обои: для каждого монитора свой файл, горизонтальный или вертикальный (по форме экрана) ---
$land = Join-Path $Root 'windows\assets\wallpaper-land.png'
$port = Join-Path $Root 'windows\assets\wallpaper-port.png'
$dir = Join-Path $HOME 'Pictures\Wallpapers'
New-Item -ItemType Directory -Force $dir | Out-Null
$wpL = Join-Path $dir 'saiko-land.png'; $wpP = Join-Path $dir 'saiko-port.png'
Copy-Item $land $wpL -Force; Copy-Item $port $wpP -Force
Set-ItemProperty 'HKCU:\Control Panel\Desktop' -Name WallpaperStyle -Value '10'
Set-ItemProperty 'HKCU:\Control Panel\Desktop' -Name TileWallpaper -Value '0'
if (-not ('SaikoWall' -as [type])) {
    Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
[StructLayout(LayoutKind.Sequential)] public struct SaikoRect { public int L, T, R, B; }
[ComImport, Guid("B92B56A9-8B55-4E14-9A89-0199BBB6F93B"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
public interface IDesktopWallpaper {
    void SetWallpaper([MarshalAs(UnmanagedType.LPWStr)] string monitorId, [MarshalAs(UnmanagedType.LPWStr)] string wallpaper);
    [return: MarshalAs(UnmanagedType.LPWStr)] string GetWallpaper([MarshalAs(UnmanagedType.LPWStr)] string monitorId);
    [return: MarshalAs(UnmanagedType.LPWStr)] string GetMonitorDevicePathAt(uint index);
    uint GetMonitorDevicePathCount();
    SaikoRect GetMonitorRECT([MarshalAs(UnmanagedType.LPWStr)] string monitorId);
    void SetBackgroundColor(uint color);
    uint GetBackgroundColor();
    void SetPosition(int position);
}
public class SaikoWall {
    [DllImport("user32.dll", CharSet = CharSet.Unicode)]
    public static extern int SystemParametersInfo(int action, int param, string value, int flags);
    public static int PerMonitor(string land, string port) {
        var dw = (IDesktopWallpaper)Activator.CreateInstance(Type.GetTypeFromCLSID(new Guid("C2CF3110-460E-4fc1-B9D0-8A1C0C9CC4BD")));
        uint n = dw.GetMonitorDevicePathCount();
        for (uint i = 0; i < n; i++) {
            string id = dw.GetMonitorDevicePathAt(i);
            SaikoRect r = dw.GetMonitorRECT(id);
            dw.SetWallpaper(id, (r.B - r.T) > (r.R - r.L) ? port : land);
        }
        dw.SetPosition(4);   // Fill
        return (int)n;
    }
}
'@
}
try { [void][SaikoWall]::PerMonitor($wpL, $wpP) }
catch { [void][SaikoWall]::SystemParametersInfo(20, 0, $wpL, 3) }   # запасной путь: одна картинка на все экраны

# --- тёмный режим и акцент системы (приглушённый сакура #d98aa6) ---
$personalize = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize'
Set-ItemProperty $personalize -Name AppsUseLightTheme -Value 0 -Type DWord
Set-ItemProperty $personalize -Name SystemUsesLightTheme -Value 0 -Type DWord
$abgr = [BitConverter]::ToInt32([byte[]](0xFF, 0xA6, 0x8A, 0xD9), 0)   # DWORD 0xAABBGGRR для #d98aa6
Set-ItemProperty 'HKCU:\Software\Microsoft\Windows\DWM' -Name AccentColor -Value $abgr -Type DWord
$accentKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Accent'
if (-not (Test-Path $accentKey)) { New-Item $accentKey -Force | Out-Null }
foreach ($name in 'AccentColorMenu', 'StartColorMenu') { Set-ItemProperty $accentKey -Name $name -Value $abgr -Type DWord }

# --- YASB: стиль подхватывается сам (watch_stylesheet) ---
$yasbDir = Join-Path $HOME '.config\yasb'
if (Test-Path $yasbDir) { Copy-Item (Join-Path $Root 'windows\yasb\styles.css') (Join-Path $yasbDir 'styles.css') -Force }

# --- Windows Terminal: фрагмент с цветами и профилем "saiko" (settings.json не трогаем) ---
$fragDir = Join-Path $env:LOCALAPPDATA 'Microsoft\Windows Terminal\Fragments\saiko'
New-Item -ItemType Directory -Force $fragDir | Out-Null
$scheme = Get-Content (Join-Path $Root 'windows\terminal\scheme.json') -Raw -Encoding UTF8 | ConvertFrom-Json
$fragment = [ordered]@{
    profiles = @(@{
        name = 'saiko'; guid = '{b2f4a6c8-5e1d-4c7a-9a3e-2d6f8b1c0a47}'
        commandline = 'powershell.exe'; colorScheme = 'saiko'
        font = @{ face = 'JetBrainsMono Nerd Font'; size = 12 }; padding = '14'
        opacity = 92; useAcrylic = $true
    })
    schemes = @($scheme)
}
[IO.File]::WriteAllText((Join-Path $fragDir 'saiko.json'), ($fragment | ConvertTo-Json -Depth 6), $Utf8)

# --- Starship ---
New-Item -ItemType Directory -Force (Join-Path $HOME '.config') | Out-Null
Copy-Item (Join-Path $Root 'windows\starship\starship.toml') (Join-Path $HOME '.config\starship.toml') -Force

Write-Host '✦ sakura applied'
