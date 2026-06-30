<#
    Setup-PSProfile.ps1
    Creates a clean, good-looking PowerShell profile - no extra modules or
    software required (only built-in PSReadLine, which ships with Windows 10).

    Writes to the CurrentUserAllHosts profile.ps1 for both Windows PowerShell 5.1
    (Documents\WindowsPowerShell\profile.ps1) and, if installed, PowerShell 7
    (Documents\PowerShell\profile.ps1) - so it works in any host (console,
    VS Code terminal, ISE) for either edition.

    Usage:
        1. Open PowerShell in this folder
        2. Run:  .\Setup-PSProfile.ps1
        3. Open a new terminal to see the changes

    If PowerShell refuses to run scripts (execution policy), run this once
    (no admin rights needed):
        Set-ExecutionPolicy RemoteSigned -Scope CurrentUser
#>

$profileContent = @'
# ===================== PowerShell Profile (auto-generated) =====================

# ----------------------------------------------------------------------------
# PSReadLine - ships with Windows 10, just reconfigure it for a nicer feel
# ----------------------------------------------------------------------------
try {
    Import-Module PSReadLine -ErrorAction Stop

    Set-PSReadLineOption -Colors @{
        Command   = 'Cyan'
        Parameter = 'DarkCyan'
        Operator  = 'DarkGray'
        Variable  = 'Green'
        String    = 'Yellow'
        Number    = 'Magenta'
        Type      = 'DarkYellow'
        Comment   = 'DarkGreen'
    }
    Set-PSReadLineOption -BellStyle None
    Set-PSReadLineOption -HistoryNoDuplicates
    Set-PSReadLineOption -MaximumHistoryCount 10000
    Set-PSReadLineKeyHandler -Key UpArrow   -Function HistorySearchBackward
    Set-PSReadLineKeyHandler -Key DownArrow -Function HistorySearchForward
    Set-PSReadLineKeyHandler -Key Tab       -Function MenuComplete

    # These options only exist on PowerShell 7.1+, skip silently on 5.1
    try {
        Set-PSReadLineOption -PredictionSource History -ErrorAction Stop
        Set-PSReadLineOption -PredictionViewStyle ListView -ErrorAction Stop
    } catch {}
} catch {}

# ----------------------------------------------------------------------------
# Whether this shell is running elevated (computed once at profile load)
# ----------------------------------------------------------------------------
$global:IsElevated = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltinRole]::Administrator)

# ----------------------------------------------------------------------------
# Current git branch (only runs if git is installed, not required)
# ----------------------------------------------------------------------------
function Get-GitBranch {
    if (-not (Get-Command git -ErrorAction SilentlyContinue)) { return $null }
    $branch = git rev-parse --abbrev-ref HEAD 2>$null
    if (-not $branch) { return $null }
    $dirty = git status --porcelain 2>$null
    if ($dirty) { return "$branch *" }
    return "$branch"
}

# ----------------------------------------------------------------------------
# "z" - jump to frequently used directories (self-tracked, no zoxide needed)
# ----------------------------------------------------------------------------
$global:ZDirsFile = Join-Path $HOME ".ps_zdirs.json"

function ConvertTo-HashtableSafe ($obj) {
    $h = @{}
    if ($obj) {
        $obj.PSObject.Properties | ForEach-Object { $h[$_.Name] = $_.Value }
    }
    return $h
}

function Update-ZDirs {
    $path = (Get-Location).Path
    if ($path -eq $HOME) { return }
    $data = @{}
    if (Test-Path $global:ZDirsFile) {
        try { $data = ConvertTo-HashtableSafe (Get-Content $global:ZDirsFile -Raw | ConvertFrom-Json) } catch { $data = @{} }
    }
    if (-not $data.ContainsKey($path)) { $data[$path] = 0 }
    $data[$path] = [int]$data[$path] + 1
    try { $data | ConvertTo-Json | Set-Content -Path $global:ZDirsFile -Encoding UTF8 } catch {}
}

function z {
    param([string]$Pattern)
    if (-not (Test-Path $global:ZDirsFile)) {
        Write-Host "No directory history yet. cd around a bit and try again." -ForegroundColor Yellow
        return
    }
    $data = ConvertTo-HashtableSafe (Get-Content $global:ZDirsFile -Raw | ConvertFrom-Json)
    if (-not $Pattern) {
        $data.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 10 |
            ForEach-Object { "{0,5}  {1}" -f $_.Value, $_.Key }
        return
    }
    $match = $data.GetEnumerator() | Where-Object { $_.Key -like "*$Pattern*" } |
        Sort-Object Value -Descending | Select-Object -First 1
    if ($match) {
        Set-Location $match.Key
    } else {
        Write-Host "No directory found matching '$Pattern'" -ForegroundColor Red
    }
}

# ----------------------------------------------------------------------------
# Pretty prompt: clock + path + git branch + ADMIN badge + command duration
# ----------------------------------------------------------------------------
function prompt {
    $lastSuccess = $?
    $time = Get-Date -Format "HH:mm:ss"

    Update-ZDirs

    $path = $ExecutionContext.SessionState.Path.CurrentLocation.Path
    $homeDir = [Environment]::GetFolderPath("UserProfile")
    if ($path.StartsWith($homeDir)) { $path = "~" + $path.Substring($homeDir.Length) }

    $Host.UI.RawUI.WindowTitle = "PS - $path"

    Write-Host ""
    Write-Host "[" -NoNewline -ForegroundColor DarkGray
    Write-Host "$env:USERNAME" -NoNewline -ForegroundColor Green
    Write-Host "@" -NoNewline -ForegroundColor DarkGray
    Write-Host "$env:COMPUTERNAME" -NoNewline -ForegroundColor Green
    Write-Host "]" -NoNewline -ForegroundColor DarkGray

    if ($global:IsElevated) {
        Write-Host " [" -NoNewline -ForegroundColor DarkGray
        Write-Host "ADMIN" -NoNewline -ForegroundColor Red
        Write-Host "]" -NoNewline -ForegroundColor DarkGray
    }

    Write-Host " [" -NoNewline -ForegroundColor DarkGray
    Write-Host "$time" -NoNewline -ForegroundColor Cyan
    Write-Host "] [" -NoNewline -ForegroundColor DarkGray
    Write-Host "$path" -NoNewline -ForegroundColor Yellow

    $branch = Get-GitBranch
    if ($branch) {
        Write-Host "] [" -NoNewline -ForegroundColor DarkGray
        Write-Host "$branch" -NoNewline -ForegroundColor Magenta
    }
    Write-Host "]" -NoNewline -ForegroundColor DarkGray

    $lastCmd = Get-History -Count 1
    if ($lastCmd -and $lastCmd.Duration.TotalMilliseconds -ge 1000) {
        $durText = "{0:N1}s" -f $lastCmd.Duration.TotalSeconds
        Write-Host " [" -NoNewline -ForegroundColor DarkGray
        Write-Host $durText -NoNewline -ForegroundColor DarkYellow
        Write-Host "]" -NoNewline -ForegroundColor DarkGray
    }
    Write-Host ""

    if ($lastSuccess) {
        Write-Host "> " -NoNewline -ForegroundColor Green
    } else {
        Write-Host "> " -NoNewline -ForegroundColor Red
    }
    return " "
}

# ----------------------------------------------------------------------------
# Handy shortcut functions
# ----------------------------------------------------------------------------
function ll      { Get-ChildItem @args | Format-Table -AutoSize }
function la       { Get-ChildItem -Force @args | Format-Table -AutoSize }
function ..       { Set-Location .. }
function ...      { Set-Location ..\.. }
function ....     { Set-Location ..\..\.. }
function home     { Set-Location $HOME }
function which    ($cmd) { Get-Command $cmd | Select-Object -ExpandProperty Source }
function mkcd     ($dir) { New-Item -ItemType Directory -Path $dir -Force | Out-Null; Set-Location $dir }
function touch    ($file) {
    if (Test-Path $file) { (Get-Item $file).LastWriteTime = Get-Date }
    else { New-Item -ItemType File -Path $file | Out-Null }
}
function reload      { . $PROFILE }
function editprofile { notepad $PROFILE }

# ----------------------------------------------------------------------------
# Git shortcuts (named to avoid clashing with built-in aliases gc/gp)
# ----------------------------------------------------------------------------
function gs    { git status }
function gpull { git pull }
function gpush { git push }
function gadd  { if ($args.Count -gt 0) { git add @args } else { git add . } }
function gcmt  ([Parameter(Mandatory)][string]$Message) { git commit -m $Message }
function glog  { git log --oneline --graph --decorate -n 20 }

# ----------------------------------------------------------------------------
# ff / grep - quick recursive file and content search
# ----------------------------------------------------------------------------
function ff ([Parameter(Mandatory)][string]$Pattern) {
    Get-ChildItem -Recurse -File -Filter "*$Pattern*" -ErrorAction SilentlyContinue |
        Select-Object -ExpandProperty FullName
}
function grep ([Parameter(Mandatory)][string]$Pattern, [string]$Path = ".") {
    Get-ChildItem -Path $Path -Recurse -File -ErrorAction SilentlyContinue |
        Select-String -Pattern $Pattern
}

# ----------------------------------------------------------------------------
# Daily productivity: clipboard, notes, password generator, file hash
# ----------------------------------------------------------------------------
function cb {
    if ($args.Count -gt 0) { ($args -join ' ') | Set-Clipboard }
    else { $input | Out-String | Set-Clipboard }
}
function pb { Get-Clipboard }

$global:NotesFile = Join-Path $HOME "notes.txt"
function note ([Parameter(Mandatory)][string]$Text) {
    "$(Get-Date -Format 'yyyy-MM-dd HH:mm') - $Text" | Add-Content -Path $global:NotesFile
}
function notes {
    if (Test-Path $global:NotesFile) { Get-Content $global:NotesFile }
    else { Write-Host "No notes yet. Use: note <text>" -ForegroundColor Yellow }
}

function genpass {
    param([int]$Length = 16)
    $chars = (48..57) + (65..90) + (97..122) + (33, 35, 36, 37, 38, 42)
    -join ((1..$Length) | ForEach-Object { [char]($chars | Get-Random) })
}

function hash ([Parameter(Mandatory)][string]$Path, [string]$Algorithm = "SHA256") {
    (Get-FileHash -Path $Path -Algorithm $Algorithm).Hash
}

# ----------------------------------------------------------------------------
# System info: uptime, battery, folder size, zip/unzip
# ----------------------------------------------------------------------------
function uptime {
    $os = Get-CimInstance Win32_OperatingSystem
    $up = (Get-Date) - $os.LastBootUpTime
    "Uptime: {0}d {1}h {2}m" -f $up.Days, $up.Hours, $up.Minutes
}

function battery {
    $b = Get-CimInstance Win32_Battery -ErrorAction SilentlyContinue
    if ($b) { "Battery: $($b.EstimatedChargeRemaining)%" }
    else { "No battery detected (desktop?)" }
}

function du {
    param([string]$Path = ".")
    $size = (Get-ChildItem -Path $Path -Recurse -File -ErrorAction SilentlyContinue |
        Measure-Object -Property Length -Sum).Sum
    "{0:N2} MB" -f ($size / 1MB)
}

function zip ([Parameter(Mandatory)][string]$Source, [Parameter(Mandatory)][string]$Destination) {
    Compress-Archive -Path $Source -DestinationPath $Destination -Force
}
function unzip ([Parameter(Mandatory)][string]$Source, [string]$Destination = ".") {
    Expand-Archive -Path $Source -DestinationPath $Destination -Force
}

# ----------------------------------------------------------------------------
# sysinfo - quick look at CPU / RAM / disk usage
# ----------------------------------------------------------------------------
function sysinfo {
    $os   = Get-CimInstance Win32_OperatingSystem
    $cpu  = Get-CimInstance Win32_Processor | Select-Object -First 1
    $disks = Get-CimInstance Win32_LogicalDisk -Filter "DriveType=3"

    $totalRAM = [math]::Round($os.TotalVisibleMemorySize / 1MB, 1)
    $freeRAM  = [math]::Round($os.FreePhysicalMemory / 1MB, 1)
    $usedRAM  = [math]::Round($totalRAM - $freeRAM, 1)

    Write-Host ""
    Write-Host "  OS     : $($os.Caption)" -ForegroundColor Cyan
    Write-Host "  CPU    : $($cpu.Name)" -ForegroundColor Cyan
    Write-Host "  RAM    : $usedRAM GB / $totalRAM GB used" -ForegroundColor Cyan
    foreach ($d in $disks) {
        $free  = [math]::Round($d.FreeSpace / 1GB, 1)
        $total = [math]::Round($d.Size / 1GB, 1)
        Write-Host "  Disk $($d.DeviceID)  : $free GB free / $total GB" -ForegroundColor Cyan
    }
    Write-Host ""
}

# ----------------------------------------------------------------------------
# myip - show public IP (needs internet, calls api.ipify.org)
# ----------------------------------------------------------------------------
function myip {
    try {
        $ip = Invoke-RestMethod -Uri "https://api.ipify.org" -TimeoutSec 5
        Write-Host "Public IP: $ip" -ForegroundColor Green
    } catch {
        Write-Host "Could not fetch IP (check your network connection)" -ForegroundColor Red
    }
}

# ----------------------------------------------------------------------------
# Welcome banner shown when a new terminal opens
# ----------------------------------------------------------------------------
Write-Host ""
Write-Host "  PowerShell $($PSVersionTable.PSVersion)" -ForegroundColor Cyan
Write-Host "  Welcome back, $env:USERNAME @ $env:COMPUTERNAME" -ForegroundColor Green
Write-Host "  $(Get-Date -Format 'dddd, dd/MM/yyyy HH:mm:ss')" -ForegroundColor DarkGray
if ($global:IsElevated) { Write-Host "  Running as Administrator" -ForegroundColor Red }
Write-Host ("  " + ("-" * 40)) -ForegroundColor DarkGray
Write-Host ""

# ===============================================================================
'@

# ---- Targets: write to the CurrentUserAllHosts profile.ps1 for each PowerShell
# edition found on this machine. This file loads regardless of which host opens
# the shell (console, VS Code terminal, ISE), unlike the host-specific
# Microsoft.PowerShell_profile.ps1 / Microsoft.VSCode_profile.ps1 files. ----
$docs = [Environment]::GetFolderPath("MyDocuments")
$targets = @( Join-Path $docs "WindowsPowerShell\profile.ps1" )
if (Get-Command pwsh -ErrorAction SilentlyContinue) {
    $targets += Join-Path $docs "PowerShell\profile.ps1"
}

foreach ($target in $targets) {
    if (Test-Path $target) {
        $backupPath = "$target.bak_$(Get-Date -Format 'yyyyMMdd_HHmmss')"
        Copy-Item -Path $target -Destination $backupPath -Force
        Write-Host "Backed up existing profile to: $backupPath" -ForegroundColor Yellow
    }

    $targetDir = Split-Path $target -Parent
    if (-not (Test-Path $targetDir)) {
        New-Item -ItemType Directory -Path $targetDir -Force | Out-Null
    }

    Set-Content -Path $target -Value $profileContent -Encoding UTF8
    Write-Host "Profile written to: $target" -ForegroundColor Green
}

# ---- Clear the legacy host-specific Windows PowerShell 5.1 profile, if present,
# so it doesn't double-execute alongside profile.ps1 in the same console session ----
$legacyHostProfile = Join-Path $docs "WindowsPowerShell\Microsoft.PowerShell_profile.ps1"
if (Test-Path $legacyHostProfile) {
    Set-Content -Path $legacyHostProfile -Value @'
# Intentionally empty.
# All profile logic now lives in profile.ps1 (CurrentUserAllHosts) in this same
# folder, so it loads for every host (console, VS Code terminal, ISE), not just
# the plain console host. See profile.ps1 next to this file.
'@ -Encoding UTF8
    Write-Host "Cleared legacy host-specific profile: $legacyHostProfile" -ForegroundColor Yellow
}

Write-Host ""
Write-Host "Open a new PowerShell terminal (Windows PowerShell or PowerShell 7) to see it." -ForegroundColor Cyan
