# install.ps1 - Windows 11 в стиле мака: GlazeWM + YASB + Windows Terminal + Starship + темы night/calm/mono
#
#   & ([scriptblock]::Create((irm https://raw.githubusercontent.com/saikoxdd/dotfiles/main/windows/install.ps1).TrimStart([char]0xFEFF))) -Theme mono
#
#   -DryRun       показать, что будет сделано, ничего не меняя
#   -KeepTaskbar  не прятать системную панель задач (по умолчанию она скрывается: её роль берёт док)
param(
    [ValidateSet('night', 'calm', 'mono')][string]$Theme = 'mono',
    [switch]$DryRun,
    [switch]$KeepTaskbar
)

$ErrorActionPreference = 'Stop'
function Step($text) { Write-Host "`n✦ $text" -ForegroundColor Magenta }
function Act($text, [scriptblock]$action) {
    if ($DryRun) { Write-Host "  [dry-run] $text" -ForegroundColor DarkGray } else { Write-Host "  $text"; & $action }
}

if ([Environment]::OSVersion.Version.Build -lt 22000) { Write-Warning 'Это Windows 10: скрипт рассчитан на Windows 11, часть эффектов не заработает.' }
if (-not (Get-Command winget -ErrorAction SilentlyContinue)) { throw 'Не найден winget. Обнови "App Installer" в Microsoft Store и запусти снова.' }

# --- откуда брать файлы: из клона репозитория или скачать архив ---
$Here = if ($PSScriptRoot) { Split-Path $PSScriptRoot -Parent } else { $null }
if ($Here -and (Test-Path (Join-Path $Here 'themes'))) {
    $Src = $Here
} else {
    Step 'скачиваю dotfiles'
    $zip = Join-Path $env:TEMP 'saiko-dotfiles.zip'
    $out = Join-Path $env:TEMP 'saiko-dotfiles'
    Invoke-WebRequest 'https://github.com/saikoxdd/dotfiles/archive/refs/heads/main.zip' -OutFile $zip -UseBasicParsing
    if (Test-Path $out) { Remove-Item $out -Recurse -Force }
    Expand-Archive $zip $out -Force
    $Src = (Get-ChildItem $out | Select-Object -First 1).FullName
}
$Dest = Join-Path $HOME '.saiko'

function Install-Pkg($id) {
    winget list --id $id --exact --accept-source-agreements *> $null
    if ($LASTEXITCODE -eq 0) { Write-Host "  уже стоит: $id"; return }
    winget install --id $id --exact --silent --accept-package-agreements --accept-source-agreements
    if ($LASTEXITCODE -ne 0) { Write-Warning "не поставилось: $id (код $LASTEXITCODE)" }
}
function Put-File($from, $to) {   # кладёт файл, старый сохраняет рядом как .bak.<время>
    New-Item -ItemType Directory -Force (Split-Path $to) | Out-Null
    if ((Test-Path $to) -and ((Get-FileHash $to).Hash -ne (Get-FileHash $from).Hash)) {
        Copy-Item $to ("$to.bak." + (Get-Date -Format 'yyyyMMdd-HHmmss')) -Force
    }
    Copy-Item $from $to -Force
}

Step 'точка восстановления'
$admin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if ($admin) {
    Act 'Checkpoint-Computer saiko' { try { Checkpoint-Computer -Description 'saiko dotfiles' -RestorePointType MODIFY_SETTINGS } catch { Write-Warning "точка не создана: $($_.Exception.Message)" } }
} else {
    Write-Warning 'Запущено не от администратора - точку восстановления пропускаю (оформление можно откатить через theme и бэкапы *.bak.*).'
}

Step 'программы (winget)'
foreach ($id in 'glzr-io.glazewm', 'AmN.yasb', 'Microsoft.WindowsTerminal', 'Starship.Starship', 'DEVCOM.JetBrainsMonoNerdFont') {
    Act $id { Install-Pkg $id }
}
# PATH после установки в этой же сессии
$env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' + [Environment]::GetEnvironmentVariable('Path', 'User')

Step 'файлы в ~\.saiko'
Act "копирую обои и скрипты в $Dest" {
    foreach ($t in 'night', 'calm', 'mono') {
        New-Item -ItemType Directory -Force (Join-Path $Dest "themes\$t") | Out-Null
        foreach ($f in 'wallpaper.png', 'wallpaper-win.png', 'wallpaper-win-portrait.png') {
            Copy-Item (Join-Path $Src "themes\$t\$f") (Join-Path $Dest "themes\$t\$f") -Force
        }
    }
    if (Test-Path (Join-Path $Dest 'windows')) { Remove-Item (Join-Path $Dest 'windows') -Recurse -Force }
    Copy-Item (Join-Path $Src 'windows') (Join-Path $Dest 'windows') -Recurse -Force
}

Step 'конфиги'
Act 'GlazeWM -> ~\.glzr\glazewm\config.yaml' { Put-File (Join-Path $Dest 'windows\glazewm\config.yaml') (Join-Path $HOME '.glzr\glazewm\config.yaml') }
Act 'YASB -> ~\.config\yasb\config.yaml' { Put-File (Join-Path $Dest 'windows\yasb\config.yaml') (Join-Path $HOME '.config\yasb\config.yaml') }
Act 'Starship -> ~\.config\starship.toml' { Put-File (Join-Path $Dest "windows\starship\starship-$Theme.toml") (Join-Path $HOME '.config\starship.toml') }

Step 'PowerShell: команда theme и Starship'
Act 'профиль PowerShell 5 и 7, ExecutionPolicy RemoteSigned для текущего пользователя' {
    try { Set-ExecutionPolicy -Scope CurrentUser -ExecutionPolicy RemoteSigned -Force } catch { Write-Warning "ExecutionPolicy не изменена: $($_.Exception.Message)" }
    $block = @'
# >>> saiko
function theme { & "$HOME\.saiko\windows\theme.ps1" @args }
if (Get-Command starship -ErrorAction SilentlyContinue) { Invoke-Expression (&starship init powershell) }
# <<< saiko
'@
    $docs = [Environment]::GetFolderPath('MyDocuments')
    foreach ($p in (Join-Path $docs 'WindowsPowerShell\Microsoft.PowerShell_profile.ps1'), (Join-Path $docs 'PowerShell\Microsoft.PowerShell_profile.ps1')) {
        New-Item -ItemType Directory -Force (Split-Path $p) | Out-Null
        $old = if (Test-Path $p) { Get-Content $p -Raw } else { '' }
        if ($old -notmatch '# >>> saiko') { Add-Content $p ("`n" + $block) }
    }
}

Step "тема $Theme"
Act 'обои, цвета Windows, YASB, GlazeWM, терминал' { & (Join-Path $Dest 'windows\theme.ps1') $Theme }
Act 'профиль saiko - по умолчанию в Windows Terminal' {
    $wt = Join-Path $env:LOCALAPPDATA 'Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe\LocalState\settings.json'
    if (Test-Path $wt) {
        $text = [IO.File]::ReadAllText($wt)
        $new = [regex]::Replace($text, '"defaultProfile"\s*:\s*"[^"]*"', '"defaultProfile": "{b2f4a6c8-5e1d-4c7a-9a3e-2d6f8b1c0a47}"')
        if ($new -ne $text) { [IO.File]::WriteAllText($wt, $new, (New-Object System.Text.UTF8Encoding($false))) }
    }
}

Step 'автозапуск и запуск'
Act 'YASB: автозапуск и старт' {
    if (Get-Command yasbc -ErrorAction SilentlyContinue) { & yasbc enable-autostart; & yasbc start } else { Write-Warning 'yasbc не найден - открой YASB из меню Пуск и включи автозапуск в трее.' }
}
Act 'GlazeWM: автозапуск и старт' {
    $gw = (Get-Command glazewm -ErrorAction SilentlyContinue).Source
    if ($gw) {
        Set-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run' -Name GlazeWM -Value "`"$gw`" start"
        Start-Process $gw -ArgumentList 'start'
    } else { Write-Warning 'glazewm не найден - запусти его из меню Пуск, потом ПКМ по значку в трее -> Run on system startup.' }
}
if (-not $KeepTaskbar) {
    Act 'системная панель задач: автоскрытие (док из YASB заменяет её)' {
        try {
            $key = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\StuckRects3'
            $settings = (Get-ItemProperty $key).Settings
            $settings[8] = 3
            Set-ItemProperty $key -Name Settings -Value $settings
            Stop-Process -Name explorer -Force   # Windows сам перезапустит проводник
        } catch { Write-Warning "панель задач не изменена: $($_.Exception.Message) (включи автоскрытие в Settings -> Personalization -> Taskbar)" }
    }
}

Write-Host "`n✦ готово. Смена темы: theme night | calm | mono (открой новое окно терминала)" -ForegroundColor Magenta
