# pet.ps1 - питомец на столе: пиксельный краб гуляет в правом нижнем углу, клик открывает Steam.
# Запуск: powershell -STA -File pet.ps1 (автозапуск прописывает install.ps1)
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase

$created = $false
$mutex = New-Object System.Threading.Mutex($true, 'saiko-pet-singleton', [ref]$created)
if (-not $created) { return }   # уже запущен

$u = 4                                    # один "пиксель" спрайта на экране, сетка 16x12
$pad = 10                                 # запас вокруг спрайта под свечение
$c = @{ body = '#FFB3CB'; hi = '#FFE3EC'; lo = '#D9769A'; eye = '#2A1238'; shadow = '#40FFFFFF' }
function Brush($hex) { (New-Object Windows.Media.BrushConverter).ConvertFromString($hex) }

function Add-Px($parent, $color, $x, $y, $w = 1, $h = 1) {
    $r = New-Object Windows.Shapes.Rectangle
    $r.Width = $w * $u; $r.Height = $h * $u; $r.Fill = Brush $color
    [Windows.Controls.Canvas]::SetLeft($r, $x * $u); [Windows.Controls.Canvas]::SetTop($r, $y * $u)
    [void]$parent.Children.Add($r)
}
function New-Layer($parent) {
    $cv = New-Object Windows.Controls.Canvas
    $cv.Width = 16 * $u; $cv.Height = 12 * $u
    $cv.RenderTransform = New-Object Windows.Media.TranslateTransform
    [void]$parent.Children.Add($cv)
    return $cv
}

$root = New-Object Windows.Controls.Canvas
$root.Width = 16 * $u + 2 * $pad; $root.Height = 12 * $u + 2 * $pad
$sprite = New-Object Windows.Controls.Canvas
$sprite.Width = 16 * $u; $sprite.Height = 12 * $u
[Windows.Controls.Canvas]::SetLeft($sprite, $pad); [Windows.Controls.Canvas]::SetTop($sprite, $pad)
$glow = New-Object Windows.Media.Effects.DropShadowEffect
$glow.Color = [Windows.Media.ColorConverter]::ConvertFromString('#FFB3CB'); $glow.BlurRadius = 9; $glow.ShadowDepth = 0; $glow.Opacity = 0.55
$sprite.Effect = $glow
[void]$root.Children.Add($sprite)

Add-Px $sprite $c.shadow 3 10.5 10 0.5
$legsA = New-Layer $sprite; foreach ($x in 3, 10) { Add-Px $legsA $c.lo $x 7.5 1 2.5 }
$legsB = New-Layer $sprite; foreach ($x in 5, 12) { Add-Px $legsB $c.lo $x 7.5 1 2.5 }
$bob = New-Layer $sprite
$armL = New-Layer $bob; Add-Px $armL $c.body 0 4 2 2
$armR = New-Layer $bob; Add-Px $armR $c.body 14 4 2 2
Add-Px $bob $c.body 2 0 12 8
Add-Px $bob $c.hi 2 0 12 0.5
Add-Px $bob $c.lo 2 7.5 12 0.5
$eyes = New-Layer $bob; Add-Px $eyes $c.eye 4 2 1 2; Add-Px $eyes $c.eye 11 2 1 2
$happy = New-Layer $bob; $happy.Visibility = 'Hidden'
foreach ($p in @(@(3, 3), @(4, 2), @(5, 3), @(10, 3), @(11, 2), @(12, 3))) { Add-Px $happy $c.eye $p[0] $p[1] }

$win = New-Object Windows.Window
$win.Title = 'saiko-pet'                  # по этому заголовку GlazeWM его игнорирует
$win.WindowStyle = 'None'; $win.AllowsTransparency = $true; $win.Background = [Windows.Media.Brushes]::Transparent
$win.Topmost = $true; $win.ShowInTaskbar = $false; $win.ShowActivated = $false; $win.ResizeMode = 'NoResize'
$win.Width = $root.Width; $win.Height = $root.Height; $win.Content = $root; $win.Cursor = [Windows.Input.Cursors]::Hand
$sw = [Windows.SystemParameters]::PrimaryScreenWidth; $sh = [Windows.SystemParameters]::PrimaryScreenHeight
$right = $sw - $win.Width - 14; $left = $right - 72 - 40                 # дорожка: 72px, как на маке
$win.Top = $sh - $win.Height - 4; $win.Left = $right

$st = @{ step = 0; hover = $false; dir = -1; wait = 60; tick = 0 }
function Set-Pose {
    $legsA.RenderTransform.Y = if ($st.step % 2) { -$u } else { 0 }
    $legsB.RenderTransform.Y = if ($st.step % 2) { 0 } else { -$u }
}
$timer = New-Object Windows.Threading.DispatcherTimer
$timer.Interval = [TimeSpan]::FromMilliseconds(90)
$timer.Add_Tick({
    $st.tick++
    $eyes.Visibility = if ($st.hover) { 'Hidden' } else { 'Visible' }
    $happy.Visibility = if ($st.hover) { 'Visible' } else { 'Hidden' }
    if ($st.hover) {                                                       # рад гостю: прыгает и машет
        $bob.RenderTransform.Y = if ($st.tick % 4 -lt 2) { 0 } else { -$u * 0.5 }
        $armL.RenderTransform.Y = if ($st.tick % 4 -lt 2) { 0 } else { -$u * 2 }
        $armR.RenderTransform.Y = if ($st.tick % 4 -lt 2) { -$u * 2 } else { 0 }
        return
    }
    $armL.RenderTransform.Y = 0; $armR.RenderTransform.Y = 0; $bob.RenderTransform.Y = 0
    if ($st.wait -gt 0) { $st.wait--; $legsA.RenderTransform.Y = 0; $legsB.RenderTransform.Y = 0; return }
    $win.Left = $win.Left + 2 * $st.dir
    $st.step++; Set-Pose
    $eyes.RenderTransform.X = $st.dir * $u                                  # смотрит по ходу
    if ($win.Left -le $left) { $st.dir = 1; $st.wait = 90 }
    elseif ($win.Left -ge $right) { $st.dir = -1; $st.wait = 90 }
})
$win.Add_MouseEnter({ $st.hover = $true })
$win.Add_MouseLeave({ $st.hover = $false })
$win.Add_MouseLeftButtonUp({ try { Start-Process 'steam://open/main' } catch { } })
$win.Add_Loaded({
    # скрыть из Alt+Tab
    Add-Type -Namespace Saiko -Name Win -MemberDefinition @'
[DllImport("user32.dll")] public static extern int GetWindowLong(System.IntPtr h, int i);
[DllImport("user32.dll")] public static extern int SetWindowLong(System.IntPtr h, int i, int v);
'@
    $h = (New-Object Windows.Interop.WindowInteropHelper($win)).Handle
    [void][Saiko.Win]::SetWindowLong($h, -20, ([Saiko.Win]::GetWindowLong($h, -20) -bor 0x80))   # WS_EX_TOOLWINDOW
    $timer.Start()
})
(New-Object Windows.Application).Run($win) | Out-Null
