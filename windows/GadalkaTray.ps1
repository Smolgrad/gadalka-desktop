#Requires -Version 5.1
<#
.SYNOPSIS
  Gadalka.tv v2.15.1 — Windows 10/11 System Tray, Live Lunar Status & Global Hotkey (Ctrl+Shift+G).
.DESCRIPTION
  Runs cleanly on Windows 10 (19041+) and Windows 11 (21H2-26H1) using built-in .NET WinForms
  with zero extra runtimes. Displays live lunar day & Card of the Day in the System Tray,
  opens an obsidian-and-gold quick menu, and registers global hotkey Ctrl+Shift+G to summon
  or hide the Gadalka.tv desktop window.
#>

Set-StrictMode -Version Latest
$ErrorActionPreference = 'SilentlyContinue'

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

# Single-instance mutex guard
$createdNew = $false
$mutex = New-Object System.Threading.Mutex($true, 'Global\GadalkaTvTray_v2150', [ref]$createdNew)
if (-not $createdNew) {
    exit 0
}

# First-party anonymous self-learning telemetry (0 PII, non-blocking)
$script:TelemetrySessionId = [guid]::NewGuid().ToString().ToLowerInvariant()
$script:TelemetryStartUtc = [DateTime]::UtcNow

function Send-GadalkaTelemetry {
    param(
        [string]$EventType,
        [string]$Target,
        [string]$Screen = 'windows_tray',
        [int]$DurationSec = 0,
        [string]$MetaTag = ''
    )
    try {
        $culture = [System.Globalization.CultureInfo]::CurrentUICulture.Name
        $lang = if ($culture.Length -ge 2) { $culture.Substring(0, 2).ToLowerInvariant() } else { 'ru' }
        $region = [System.Globalization.RegionInfo]::CurrentRegion.TwoLetterISORegionName.ToLowerInvariant()
        if ([string]::IsNullOrWhiteSpace($region) -or $region.Length -ne 2) { $region = 'ru' }
        $payload = [ordered]@{
            appId     = 'gadalka_desktop_windows'
            eventType = $EventType
            target    = $Target
            country   = $region
            lang      = $lang
            platform  = 'desktop_windows'
            sessionId = $script:TelemetrySessionId
            screen    = $Screen
        }
        if ($DurationSec -gt 0) { $payload.durationSec = [Math]::Min(7200, $DurationSec) }
        if (-not [string]::IsNullOrWhiteSpace($MetaTag)) { $payload.metaTag = $MetaTag }
        $json = $payload | ConvertTo-Json -Compress
        $wc = New-Object System.Net.WebClient
        $wc.Encoding = [System.Text.Encoding]::UTF8
        $wc.Headers.Add('Content-Type', 'application/json')
        $wc.Headers.Add('User-Agent', 'GadalkaDesktop/2.15.1 (Windows)')
        [void]$wc.UploadStringAsync([Uri]'https://api.app.gadalka.tv/v1/analytics/event', 'POST', $json)
    } catch {}
}

# Win32 Global Hotkey (Ctrl+Shift+G) & Window Toggle helper
$win32Code = @"
using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;
using System.Text;
using System.Windows.Forms;

public sealed class GadalkaHotkeyWindow : NativeWindow, IDisposable {
    public const int WM_HOTKEY = 0x0312;
    public const uint MOD_CONTROL = 0x0002;
    public const uint MOD_SHIFT = 0x0004;
    public const uint MOD_NOREPEAT = 0x4000;
    public const uint VK_G = 0x47;
    private const int HOTKEY_ID = 0x4744;

    [DllImport("user32.dll", SetLastError = true)]
    private static extern bool RegisterHotKey(IntPtr hWnd, int id, uint fsModifiers, uint vk);

    [DllImport("user32.dll", SetLastError = true)]
    private static extern bool UnregisterHotKey(IntPtr hWnd, int id);

    public event EventHandler HotkeyPressed;
    public bool Registered { get; private set; }

    public GadalkaHotkeyWindow() {
        this.CreateHandle(new CreateParams());
        this.Registered = RegisterHotKey(this.Handle, HOTKEY_ID, MOD_CONTROL | MOD_SHIFT | MOD_NOREPEAT, VK_G);
        if (!this.Registered) {
            this.Registered = RegisterHotKey(this.Handle, HOTKEY_ID, MOD_CONTROL | MOD_SHIFT, VK_G);
        }
    }

    protected override void WndProc(ref Message m) {
        if (m.Msg == WM_HOTKEY && m.WParam.ToInt32() == HOTKEY_ID) {
            var handler = HotkeyPressed;
            if (handler != null) handler(this, EventArgs.Empty);
        }
        base.WndProc(ref m);
    }

    public void Dispose() {
        if (this.Handle != IntPtr.Zero) {
            UnregisterHotKey(this.Handle, HOTKEY_ID);
            this.DestroyHandle();
        }
    }
}

public static class GadalkaWindowControl {
    private delegate bool EnumWindowsProc(IntPtr hWnd, IntPtr lParam);

    [DllImport("user32.dll")]
    private static extern bool EnumWindows(EnumWindowsProc lpEnumFunc, IntPtr lParam);

    [DllImport("user32.dll")]
    private static extern bool IsWindowVisible(IntPtr hWnd);

    [DllImport("user32.dll")]
    private static extern bool IsIconic(IntPtr hWnd);

    [DllImport("user32.dll")]
    private static extern IntPtr GetForegroundWindow();

    [DllImport("user32.dll")]
    private static extern bool SetForegroundWindow(IntPtr hWnd);

    [DllImport("user32.dll")]
    private static extern bool ShowWindow(IntPtr hWnd, int nCmdShow);

    [DllImport("user32.dll", CharSet = CharSet.Unicode)]
    private static extern int GetWindowText(IntPtr hWnd, StringBuilder lpString, int nMaxCount);

    private const int SW_MINIMIZE = 6;
    private const int SW_RESTORE = 9;

    public static bool ToggleExistingWindow() {
        IntPtr found = IntPtr.Zero;
        EnumWindows((hWnd, lParam) => {
            if (!IsWindowVisible(hWnd)) return true;
            var sb = new StringBuilder(256);
            if (GetWindowText(hWnd, sb, sb.Capacity) > 0) {
                var title = sb.ToString();
                if (title.IndexOf("Gadalka", StringComparison.OrdinalIgnoreCase) >= 0 ||
                    title.IndexOf("Гадалка", StringComparison.OrdinalIgnoreCase) >= 0) {
                    found = hWnd;
                    return false;
                }
            }
            return true;
        }, IntPtr.Zero);

        if (found == IntPtr.Zero) return false;

        if (GetForegroundWindow() == found && !IsIconic(found)) {
            ShowWindow(found, SW_MINIMIZE);
        } else {
            if (IsIconic(found)) ShowWindow(found, SW_RESTORE);
            SetForegroundWindow(found);
        }
        return true;
    }
}

public sealed class GadalkaDarkColorTable : ProfessionalColorTable {
    private static readonly System.Drawing.Color Bg = System.Drawing.Color.FromArgb(12, 10, 16);
    private static readonly System.Drawing.Color Surface = System.Drawing.Color.FromArgb(24, 20, 32);
    private static readonly System.Drawing.Color Gold = System.Drawing.Color.FromArgb(212, 175, 55);

    public override System.Drawing.Color ToolStripDropDownBackground => Bg;
    public override System.Drawing.Color ImageMarginGradientBegin => Bg;
    public override System.Drawing.Color ImageMarginGradientMiddle => Bg;
    public override System.Drawing.Color ImageMarginGradientEnd => Bg;
    public override System.Drawing.Color MenuBorder => Gold;
    public override System.Drawing.Color MenuItemBorder => Gold;
    public override System.Drawing.Color MenuItemSelected => Surface;
    public override System.Drawing.Color SeparatorDark => System.Drawing.Color.FromArgb(65, 212, 175, 55);
    public override System.Drawing.Color SeparatorLight => Bg;
}
"@

Add-Type -TypeDefinition $win32Code -ReferencedAssemblies @('System.Windows.Forms', 'System.Drawing')

# Offline astronomical fallback + live API fetch
function Get-OfflineRitualSnapshot {
    $nowUtc = [DateTime]::UtcNow
    $refMoon = [DateTime]::new(2000, 1, 6, 18, 14, 0, [DateTimeKind]::Utc)
    $synodic = 29.53058867
    $elapsed = ($nowUtc - $refMoon).TotalDays
    $cycle = $elapsed % $synodic
    if ($cycle -lt 0) { $cycle += $synodic }
    $lunarDay = [Math]::Min(30, [Math]::Max(1, [int][Math]::Floor($cycle) + 1))

    $phase = if ($lunarDay -eq 1 -or $lunarDay -ge 29) { 'Новолуние' }
        elseif ($lunarDay -le 13) { 'Растущая Луна' }
        elseif ($lunarDay -le 16) { 'Полнолуние' }
        else { 'Убывающая Луна' }

    $arcana = @(
        @{ name='Шут'; advice='Один лёгкий и честный шаг откроет новую дорогу.' },
        @{ name='Маг'; advice='В ваших руках уже есть всё нужное — соберите фокус на главном.' },
        @{ name='Жрица'; advice='Не торопите события: верный ответ придёт в тишине.' },
        @{ name='Императрица'; advice='Поберегите себя и окружите дом теплом.' },
        @{ name='Император'; advice='Спокойный порядок и ясные границы дадут опору.' },
        @{ name='Иерофант'; advice='Прислушайтесь к проверенной мудрости.' },
        @{ name='Влюблённые'; advice='Откройте тёплый и честный диалог без спешки.' },
        @{ name='Колесница'; advice='Соберите волю в единый вектор и смело двигайтесь вперёд.' },
        @{ name='Сила'; advice='Мягкое терпение сегодня сильнее нажима.' },
        @{ name='Отшельник'; advice='Полчаса тишины сделают решение очевидным.' },
        @{ name='Колесо Фортуны'; advice='Ловите благой поворот обстоятельств.' },
        @{ name='Справедливость'; advice='Взвешенное решение закрепит прочный результат.' },
        @{ name='Повешенный'; advice='Новый взгляд и пауза сберегут ваши силы.' },
        @{ name='Смерть'; advice='Отпустите отжившее — впереди светлое обновление.' },
        @{ name='Умеренность'; advice='Спокойный ритм и терпение бережно соединят всё нужное.' },
        @{ name='Дьявол'; advice='Сохраняйте ясность и внутреннюю свободу выбора.' },
        @{ name='Башня'; advice='Освобождение от лишнего открывает прочный фундамент.' },
        @{ name='Звезда'; advice='Верьте в дальнюю цель — день наполнен поддержкой.' },
        @{ name='Луна'; advice='Проверяйте предчувствия мягко, без поспешных выводов.' },
        @{ name='Солнце'; advice='Светлый день для добрых вестей и смелых планов.' },
        @{ name='Суд'; advice='Прислушайтесь к внутреннему зову и важному шагу.' },
        @{ name='Мир'; advice='Поблагодарите пройденный путь — открывается новый простор.' }
    )
    $card = $arcana[($nowUtc.DayOfYear + $lunarDay) % $arcana.Count]
    $power = if ($lunarDay -le 13) { '11:00-13:30' } elseif ($lunarDay -le 16) { '19:30-21:30' } else { '20:00-22:00' }

    return [PSCustomObject]@{
        LunarDay    = $lunarDay
        PhaseName   = $phase
        CardName    = $card.name
        CardAdvice  = $card.advice
        PowerWindow = $power
        PowerLabel  = 'Благоприятное окно дня'
    }
}

function Get-LiveRitualSnapshot {
    $snap = Get-OfflineRitualSnapshot
    try {
        $daily = Invoke-RestMethod -Uri 'https://api.app.gadalka.tv/v1/daily' -TimeoutSec 8 -Headers @{ 'User-Agent' = 'GadalkaDesktop/2.15.1 (Windows)' }
        if ($daily -and $daily.moon -and $daily.cardOfTheDay) {
            $snap.LunarDay = [int]$daily.moon.lunarDay
            $snap.PhaseName = [string]$daily.moon.phaseName
            $snap.CardName = [string]$daily.cardOfTheDay.name
            $snap.CardAdvice = [string]$daily.cardOfTheDay.advice
        }
    } catch {}
    try {
        $timing = Invoke-RestMethod -Uri 'https://api.app.gadalka.tv/v1/daily/timing?market=ru' -TimeoutSec 8 -Headers @{ 'User-Agent' = 'GadalkaDesktop/2.15.1 (Windows)' }
        if ($timing -and $timing.peakWindow) {
            $snap.PowerWindow = "$($timing.peakWindow.start)-$($timing.peakWindow.end)"
            $snap.PowerLabel = [string]$timing.peakWindow.label
        }
    } catch {}
    return $snap
}

function Open-GadalkaUrl([string]$Url) {
    $edgePaths = @(
        "$env:ProgramFiles(x86)\Microsoft\Edge\Application\msedge.exe",
        "$env:ProgramFiles\Microsoft\Edge\Application\msedge.exe",
        "$env:ProgramFiles\Google\Chrome\Application\chrome.exe",
        "$env:ProgramFiles(x86)\Google\Chrome\Application\chrome.exe"
    )
    foreach ($browser in $edgePaths) {
        if (Test-Path $browser) {
            Start-Process -FilePath $browser -ArgumentList "--app=$Url --window-size=1180,820"
            return
        }
    }
    Start-Process $Url
}

function Get-TrayIcon {
    $localIco = Join-Path $PSScriptRoot 'Gadalka.ico'
    if (Test-Path $localIco) {
        try { return New-Object System.Drawing.Icon($localIco) } catch {}
    }
    # Synthesize crisp obsidian + gold emblem icon
    $bmp = New-Object System.Drawing.Bitmap(32, 32)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $g.Clear([System.Drawing.Color]::FromArgb(8, 7, 11))
    $pen = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(212, 175, 55), 2)
    $g.DrawEllipse($pen, 2, 2, 27, 27)
    $goldBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(226, 189, 99))
    $font = New-Object System.Drawing.Font('Segoe UI Symbol', 16, [System.Drawing.FontStyle]::Bold)
    $sf = New-Object System.Drawing.StringFormat
    $sf.Alignment = [System.Drawing.StringAlignment]::Center
    $sf.LineAlignment = [System.Drawing.StringAlignment]::Center
    $g.DrawString([char]0x2726, $font, $goldBrush, [System.Drawing.RectangleF]::new(0, 0, 32, 32), $sf)
    $g.Dispose()
    $hIcon = $bmp.GetHicon()
    return [System.Drawing.Icon]::FromHandle($hIcon)
}

function Get-StartupShortcutPath {
    $startupDir = [Environment]::GetFolderPath('Startup')
    return (Join-Path $startupDir 'Gadalka Live Tray.lnk')
}

function Set-AutostartEnabled([bool]$Enable) {
    $lnk = Get-StartupShortcutPath
    if ($Enable) {
        $shell = New-Object -ComObject WScript.Shell
        $sc = $shell.CreateShortcut($lnk)
        $sc.TargetPath = 'powershell.exe'
        $sc.Arguments = "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$PSCommandPath`""
        $sc.WorkingDirectory = $PSScriptRoot
        $ico = Join-Path $PSScriptRoot 'Gadalka.ico'
        if (Test-Path $ico) { $sc.IconLocation = $ico }
        $sc.Description = 'Gadalka.tv Live Lunar Tray (Ctrl+Shift+G)'
        $sc.Save()
    } elseif (Test-Path $lnk) {
        Remove-Item $lnk -Force
    }
}

# Build NotifyIcon + Obsidian/Gold ContextMenuStrip
$script:Snapshot = Get-OfflineRitualSnapshot

$notifyIcon = New-Object System.Windows.Forms.NotifyIcon
$notifyIcon.Icon = Get-TrayIcon
$notifyIcon.Visible = $true

$menu = New-Object System.Windows.Forms.ContextMenuStrip
$menu.Renderer = New-Object System.Windows.Forms.ToolStripProfessionalRenderer(New-Object GadalkaDarkColorTable)
$menu.ForeColor = [System.Drawing.Color]::FromArgb(244, 240, 232)
$menu.BackColor = [System.Drawing.Color]::FromArgb(12, 10, 16)
$menu.Font = New-Object System.Drawing.Font('Segoe UI', 9.5)

$itemHeader = New-Object System.Windows.Forms.ToolStripMenuItem('✦ Gadalka.tv')
$itemHeader.Enabled = $false
$itemHeader.ForeColor = [System.Drawing.Color]::FromArgb(226, 189, 99)

$itemPower = New-Object System.Windows.Forms.ToolStripMenuItem('Час силы: загрузка…')
$itemPower.Enabled = $false

$itemToday = New-Object System.Windows.Forms.ToolStripMenuItem('Карта дня')
$itemToday.Add_Click({ Send-GadalkaTelemetry -EventType 'tab_click' -Target 'today' -MetaTag 'tray_menu'; Open-GadalkaUrl 'https://app.gadalka.tv/' })

$itemChat = New-Object System.Windows.Forms.ToolStripMenuItem('✦ Чат с Татьяной')
$itemChat.Font = New-Object System.Drawing.Font('Segoe UI', 9.5, [System.Drawing.FontStyle]::Bold)
$itemChat.ForeColor = [System.Drawing.Color]::FromArgb(226, 189, 99)
$itemChat.Add_Click({ Send-GadalkaTelemetry -EventType 'tatiana_chat_click' -Target 'chat' -MetaTag 'tray_menu'; Open-GadalkaUrl 'https://app.gadalka.tv/chat' })

$itemKumalak = New-Object System.Windows.Forms.ToolStripMenuItem('Кумалак 41')
$itemKumalak.Add_Click({ Send-GadalkaTelemetry -EventType 'tab_click' -Target 'kumalak' -MetaTag 'tray_menu'; Open-GadalkaUrl 'https://app.gadalka.tv/kumalak/index.html' })

$itemTarot = New-Object System.Windows.Forms.ToolStripMenuItem('Таро 78')
$itemTarot.Add_Click({ Send-GadalkaTelemetry -EventType 'tab_click' -Target 'tarot78' -MetaTag 'tray_menu'; Open-GadalkaUrl 'https://app.gadalka.tv/tarot78/' })

$itemDreams = New-Object System.Windows.Forms.ToolStripMenuItem('Сонник')
$itemDreams.Add_Click({ Send-GadalkaTelemetry -EventType 'tab_click' -Target 'dreams' -MetaTag 'tray_menu'; Open-GadalkaUrl 'https://app.gadalka.tv/sonnik/' })

$itemToggle = New-Object System.Windows.Forms.ToolStripMenuItem('Показать / Скрыть окно (Ctrl+Shift+G)')
$itemToggle.Add_Click({
    if (-not [GadalkaWindowControl]::ToggleExistingWindow()) {
        Open-GadalkaUrl 'https://app.gadalka.tv/'
    }
})

$itemNotify = New-Object System.Windows.Forms.ToolStripMenuItem('Показать подсказку дня сейчас')
$itemNotify.Add_Click({
    $s = $script:Snapshot
    $notifyIcon.BalloonTipTitle = "✦ $($s.LunarDay) л.д. · $($s.CardName)"
    $notifyIcon.BalloonTipText = "Час силы: $($s.PowerWindow)`n$($s.CardAdvice)"
    $notifyIcon.ShowBalloonTip(7000)
})

$itemRefresh = New-Object System.Windows.Forms.ToolStripMenuItem('Обновить лунный ритм')

$itemAutostart = New-Object System.Windows.Forms.ToolStripMenuItem('Автозапуск с Windows')
$itemAutostart.CheckOnClick = $true
$itemAutostart.Checked = (Test-Path (Get-StartupShortcutPath))
$itemAutostart.Add_Click({ Set-AutostartEnabled $itemAutostart.Checked })

$itemExit = New-Object System.Windows.Forms.ToolStripMenuItem('Выход')

[void]$menu.Items.Add($itemHeader)
[void]$menu.Items.Add($itemPower)
[void]$menu.Items.Add((New-Object System.Windows.Forms.ToolStripSeparator))
[void]$menu.Items.Add($itemToday)
[void]$menu.Items.Add($itemChat)
[void]$menu.Items.Add($itemKumalak)
[void]$menu.Items.Add($itemTarot)
[void]$menu.Items.Add($itemDreams)
[void]$menu.Items.Add((New-Object System.Windows.Forms.ToolStripSeparator))
[void]$menu.Items.Add($itemToggle)
[void]$menu.Items.Add($itemNotify)
[void]$menu.Items.Add($itemRefresh)
[void]$menu.Items.Add($itemAutostart)
[void]$menu.Items.Add((New-Object System.Windows.Forms.ToolStripSeparator))
[void]$menu.Items.Add($itemExit)

$notifyIcon.ContextMenuStrip = $menu

function Update-TrayUI {
    $script:Snapshot = Get-LiveRitualSnapshot
    $s = $script:Snapshot
    $tip = "Gadalka · $($s.LunarDay) л.д. · $($s.CardName) · $($s.PowerWindow)"
    if ($tip.Length -gt 63) { $tip = $tip.Substring(0, 62) + '…' }
    $notifyIcon.Text = $tip
    $itemHeader.Text = "✦ $($s.LunarDay) л.д. ($($s.PhaseName)) · $($s.CardName)"
    $itemPower.Text = "Час силы: $($s.PowerWindow)"
}

$itemRefresh.Add_Click({ Update-TrayUI })
$notifyIcon.Add_DoubleClick({
    if (-not [GadalkaWindowControl]::ToggleExistingWindow()) {
        Open-GadalkaUrl 'https://app.gadalka.tv/'
    }
})

# Global Hotkey Ctrl+Shift+G
$hotkeyWin = New-Object GadalkaHotkeyWindow
$hotkeyWin.add_HotkeyPressed({
    Send-GadalkaTelemetry -EventType 'tool_used' -Target 'desktop_hotkey' -MetaTag 'ctrl_shift_g'
    if (-not [GadalkaWindowControl]::ToggleExistingWindow()) {
        Open-GadalkaUrl 'https://app.gadalka.tv/'
    }
})

# Refresh every 30 minutes
$timer = New-Object System.Windows.Forms.Timer
$timer.Interval = 1800000
$timer.Add_Tick({ Update-TrayUI })
$timer.Start()

$itemExit.Add_Click({
    $dwell = [int][Math]::Round(([DateTime]::UtcNow - $script:TelemetryStartUtc).TotalSeconds)
    if ($dwell -gt 0) {
        Send-GadalkaTelemetry -EventType 'screen_dwell' -Target 'windows_tray' -DurationSec $dwell -MetaTag 'tray_exit'
    }
    $timer.Stop()
    $hotkeyWin.Dispose()
    $notifyIcon.Visible = $false
    $notifyIcon.Dispose()
    $mutex.ReleaseMutex()
    $mutex.Dispose()
    [System.Windows.Forms.Application]::Exit()
})

Send-GadalkaTelemetry -EventType 'app_open' -Target 'windows_tray_start'
Update-TrayUI
[System.Windows.Forms.Application]::Run()
