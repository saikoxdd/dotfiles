# install.ps1 - Windows 11 в японском аниме-стиле: GlazeWM + YASB + Windows Terminal + Starship + питомец.
#
#   & ([scriptblock]::Create((irm https://raw.githubusercontent.com/saikoxdd/dotfiles/main/windows/install.ps1).TrimStart([char]0xFEFF)))
#
#   -DryRun       показать, что будет сделано, ничего не меняя
#   -KeepTaskbar  не прятать системную панель задач (по умолчанию она скрывается: её роль берёт док)
#   -NoPet        не ставить питомца
param(
    [switch]$DryRun,
    [switch]$KeepTaskbar,
    [switch]$NoPet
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
if ($Here -and (Test-Path (Join-Path $Here 'windows'))) {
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
    Write-Warning 'Запущено не от администратора - точку восстановления пропускаю (конфиги сохраняются рядом как *.bak.*).'
}

# --- Wallpaper Engine и MyDockFinder перебивают обои и док: останавливаем и убираем автозапуск (программы не удаляются) ---
Step 'отключаю Wallpaper Engine и MyDockFinder'
Act 'процессы, службы, автозапуск, задачи планировщика' {
    $pat = 'wallpaper_engine|wallpaper(32|64)|webwallpaper|wallpaperservice|MyDockFinder|DockFinder'
    $backup = Join-Path $Dest 'disabled-autostart.txt'
    New-Item -ItemType Directory -Force $Dest | Out-Null
    function Note($line) { Write-Host "    $line"; Add-Content $backup $line }
    foreach ($p in Get-Process -ErrorAction SilentlyContinue) {
        $path = try { $p.Path } catch { $null }
        if ($p.ProcessName -match $pat -or ($path -and $path -match 'wallpaper_engine|MyDockFinder')) {
            try { Stop-Process -Id $p.Id -Force; Note "остановлен процесс $($p.ProcessName)" } catch { }
        }
    }
    foreach ($s in Get-Service -ErrorAction SilentlyContinue | Where-Object { $_.Name -match $pat -or $_.DisplayName -match 'Wallpaper Engine|MyDockFinder' }) {
        try { Stop-Service $s.Name -Force -ErrorAction Stop; Set-Service $s.Name -StartupType Disabled; Note "отключена служба $($s.Name)" } catch { Write-Warning "служба $($s.Name): $($_.Exception.Message)" }
    }
    foreach ($key in 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run', 'HKLM:\Software\Microsoft\Windows\CurrentVersion\Run', 'HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Run') {
        if (-not (Test-Path $key)) { continue }
        $props = Get-ItemProperty $key
        foreach ($n in $props.PSObject.Properties.Name | Where-Object { $_ -notmatch '^PS' }) {
            if ($n -match 'Wallpaper|MyDockFinder|DockFinder' -or [string]$props.$n -match $pat) {
                try { Remove-ItemProperty $key -Name $n -ErrorAction Stop; Note "убран автозапуск $n = $($props.$n)" } catch { Write-Warning "автозапуск ${n}: $($_.Exception.Message)" }
            }
        }
    }
    foreach ($folder in [Environment]::GetFolderPath('Startup'), [Environment]::GetFolderPath('CommonStartup')) {
        if (-not (Test-Path $folder)) { continue }
        foreach ($f in Get-ChildItem $folder -ErrorAction SilentlyContinue | Where-Object { $_.Name -match 'Wallpaper|MyDockFinder|DockFinder' }) {
            try { Move-Item $f.FullName (Join-Path $Dest ($f.Name + '.disabled')) -Force; Note "убран ярлык автозапуска $($f.Name)" } catch { Write-Warning "ярлык $($f.Name): $($_.Exception.Message)" }
        }
    }
    foreach ($t in Get-ScheduledTask -ErrorAction SilentlyContinue | Where-Object { $_.TaskName -match 'Wallpaper|MyDockFinder|DockFinder' }) {
        try { Disable-ScheduledTask -TaskName $t.TaskName -TaskPath $t.TaskPath -ErrorAction Stop | Out-Null; Note "отключена задача $($t.TaskName)" } catch { Write-Warning "задача $($t.TaskName): $($_.Exception.Message)" }
    }
}

Step 'программы (winget)'
foreach ($id in 'glzr-io.glazewm', 'AmN.yasb', 'Microsoft.WindowsTerminal', 'Starship.Starship', 'DEVCOM.JetBrainsMonoNerdFont') {
    Act $id { Install-Pkg $id }
}
# PATH после установки в этой же сессии
$env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' + [Environment]::GetEnvironmentVariable('Path', 'User')

Step 'файлы в ~\.saiko'
Act "копирую скрипты и обои в $Dest" {
    if (Test-Path (Join-Path $Dest 'windows')) { Remove-Item (Join-Path $Dest 'windows') -Recurse -Force }
    Copy-Item (Join-Path $Src 'windows') (Join-Path $Dest 'windows') -Recurse -Force
}

Step 'конфиги'
Act 'GlazeWM -> ~\.glzr\glazewm\config.yaml' { Put-File (Join-Path $Dest 'windows\glazewm\config.yaml') (Join-Path $HOME '.glzr\glazewm\config.yaml') }
Act 'YASB -> ~\.config\yasb\config.yaml' { Put-File (Join-Path $Dest 'windows\yasb\config.yaml') (Join-Path $HOME '.config\yasb\config.yaml') }

Step 'PowerShell: Starship'
Act 'профиль PowerShell 5 и 7, ExecutionPolicy RemoteSigned для текущего пользователя' {
    try { Set-ExecutionPolicy -Scope CurrentUser -ExecutionPolicy RemoteSigned -Force } catch { Write-Warning "ExecutionPolicy не изменена: $($_.Exception.Message)" }
    $block = @'
# >>> saiko
if (Get-Command starship -ErrorAction SilentlyContinue) { Invoke-Expression (&starship init powershell) }
# <<< saiko
'@
    $docs = [Environment]::GetFolderPath('MyDocuments')
    foreach ($p in (Join-Path $docs 'WindowsPowerShell\Microsoft.PowerShell_profile.ps1'), (Join-Path $docs 'PowerShell\Microsoft.PowerShell_profile.ps1')) {
        New-Item -ItemType Directory -Force (Split-Path $p) | Out-Null
        $old = if (Test-Path $p) { Get-Content $p -Raw } else { '' }
        if ($null -eq $old) { $old = '' }
        $clean = [regex]::Replace($old, '(?s)\r?\n?# >>> saiko.*?# <<< saiko\r?\n?', '')   # старый блок (с командой theme) заменяется новым
        Set-Content $p ($clean.TrimEnd() + "`r`n`r`n" + $block + "`r`n")
    }
}

Step 'оформление'
Act 'обои на каждый монитор, цвета Windows, YASB, терминал' { & (Join-Path $Dest 'windows\apply.ps1') }
Act 'профиль saiko - по умолчанию в Windows Terminal' {
    $wt = Join-Path $env:LOCALAPPDATA 'Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe\LocalState\settings.json'
    if (Test-Path $wt) {
        $text = [IO.File]::ReadAllText($wt)
        $new = [regex]::Replace($text, '"defaultProfile"\s*:\s*"[^"]*"', '"defaultProfile": "{b2f4a6c8-5e1d-4c7a-9a3e-2d6f8b1c0a47}"')
        if ($new -ne $text) { [IO.File]::WriteAllText($wt, $new, (New-Object System.Text.UTF8Encoding($false))) }
    }
}

Step 'автозапуск и запуск'
$run = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
Act 'YASB: автозапуск и старт' {
    if (Get-Command yasbc -ErrorAction SilentlyContinue) { & yasbc enable-autostart; & yasbc start } else { Write-Warning 'yasbc не найден - открой YASB из меню Пуск и включи автозапуск в трее.' }
}
Act 'GlazeWM: автозапуск и старт' {
    $gw = (Get-Command glazewm -ErrorAction SilentlyContinue).Source
    if ($gw) {
        Set-ItemProperty $run -Name GlazeWM -Value "`"$gw`" start"
        Start-Process $gw -ArgumentList 'start'
    } else { Write-Warning 'glazewm не найден - запусти его из меню Пуск, потом ПКМ по значку в трее -> Run on system startup.' }
}
if (-not $NoPet) {
    Act 'питомец: автозапуск и старт (клик открывает Steam)' {
        $pet = Join-Path $Dest 'windows\pet\pet.ps1'
        $cmd = "powershell.exe -NoProfile -WindowStyle Hidden -STA -ExecutionPolicy Bypass -File `"$pet`""
        Set-ItemProperty $run -Name SaikoPet -Value $cmd
        Start-Process powershell.exe -ArgumentList '-NoProfile', '-WindowStyle', 'Hidden', '-STA', '-ExecutionPolicy', 'Bypass', '-File', "`"$pet`""
    }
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

Write-Host "`n✦ готово. Повторить оформление: & `"$HOME\.saiko\windows\apply.ps1`"" -ForegroundColor Magenta
