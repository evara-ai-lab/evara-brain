<#
  evara.ps1 - Evara status check ("doctor")
  Shows the Evara logo, then what is installed, what is missing, and how to fix it.
  Read-only: it changes nothing on the PC.

  Run:   powershell -ExecutionPolicy Bypass -File C:\Evara\brain\scripts\evara.ps1
  After "Install-EvaraCommand" (below) you can just type:  evara
#>
param(
  [switch]$Install,   # add the "evara" command to your PowerShell profile
  [switch]$Report     # also save the result to Evara-Status.txt on the Desktop
)

$ErrorActionPreference = 'SilentlyContinue'
$Brain = if ($env:EVARA_BRAIN) { $env:EVARA_BRAIN } else { 'C:\Evara\brain' }
$Inbox = if ($env:EVARA_INBOX) { $env:EVARA_INBOX } else { 'C:\Evara\lessons-inbox' }
$Drive = if ($env:EVARA_DRIVE) { $env:EVARA_DRIVE } else { 'G:\Shared drives' }

if ($Install) {
  $line = "function evara { powershell -ExecutionPolicy Bypass -File `"$PSCommandPath`" @args }"
  if (-not (Test-Path $PROFILE)) { New-Item -ItemType File -Path $PROFILE -Force | Out-Null }
  if (-not (Select-String -Path $PROFILE -Pattern 'function evara' -Quiet)) {
    Add-Content -Path $PROFILE -Value $line
  }
  Write-Host "Done. Open a new PowerShell window and type: evara" -ForegroundColor Green
  return
}

# ---------- logo ----------
$logo = @'

   ███████╗██╗   ██╗ █████╗ ██████╗  █████╗
   ██╔════╝██║   ██║██╔══██╗██╔══██╗██╔══██╗
   █████╗  ██║   ██║███████║██████╔╝███████║
   ██╔══╝  ╚██╗ ██╔╝██╔══██║██╔══██╗██╔══██║
   ███████╗ ╚████╔╝ ██║  ██║██║  ██║██║  ██║
   ╚══════╝  ╚═══╝  ╚═╝  ╚═╝╚═╝  ╚═╝╚═╝  ╚═╝
          E N G I N E E R I N G   ·   A I
'@
try { [Console]::OutputEncoding = [Text.Encoding]::UTF8 } catch {}
Write-Host $logo -ForegroundColor Cyan
Write-Host ("   {0}  ·  {1}  ·  {2}" -f $env:COMPUTERNAME, $env:USERNAME, (Get-Date -Format 'yyyy-MM-dd HH:mm')) -ForegroundColor DarkGray
Write-Host ""

# ---------- checks ----------
$results = New-Object System.Collections.ArrayList

function Add-Result($group, $name, $ok, $detail, $fix, [switch]$Optional) {
  $state = if ($ok) { 'OK' } elseif ($Optional) { 'OPTIONAL' } else { 'MISSING' }
  [void]$results.Add([pscustomobject]@{ Group=$group; Name=$name; State=$state; Detail=$detail; Fix=$fix })
}

function Get-Version($cmd, $argsList) {
  if (-not (Get-Command $cmd -ErrorAction SilentlyContinue)) { return $null }
  $out = & $cmd @argsList 2>&1 | Select-Object -First 1
  if ($out) { return ($out.ToString().Trim()) } else { return 'installed' }
}

# 1. Base programs
$programs = @(
  @{ n='Git';         c='git';    a=@('--version'); f='winget install -e --id Git.Git' },
  @{ n='GitHub CLI';  c='gh';     a=@('--version'); f='winget install -e --id GitHub.cli' },
  @{ n='Python';      c='python'; a=@('--version'); f='winget install -e --id Python.Python.3.12' },
  @{ n='Node.js';     c='node';   a=@('-v');        f='winget install -e --id OpenJS.NodeJS.LTS' },
  @{ n='uv';          c='uv';     a=@('--version'); f='winget install -e --id astral-sh.uv' },
  @{ n='Claude Code'; c='claude'; a=@('--version'); f='Run the Kit install script, then open a NEW PowerShell' }
)
foreach ($p in $programs) {
  $v = Get-Version $p.c $p.a
  Add-Result 'Programs' $p.n ([bool]$v) $v $p.f
}
$ff = Get-Version 'ffmpeg' @('-version')
Add-Result 'Programs' 'FFmpeg' ([bool]$ff) ($(if ($ff) { 'installed' })) 'winget install -e --id Gyan.FFmpeg' -Optional

# 2. Accounts
$ghUser = $null
if (Get-Command gh -ErrorAction SilentlyContinue) { $ghUser = (gh api user --jq .login 2>$null) }
Add-Result 'Accounts' 'GitHub sign-in' ([bool]$ghUser) $ghUser 'gh auth login   then   gh auth setup-git'

$claudeDir = Join-Path $env:USERPROFILE '.claude'
Add-Result 'Accounts' 'Claude Code sign-in' (Test-Path $claudeDir) ($(if (Test-Path $claudeDir) { $claudeDir })) 'Type: claude   and sign in with the company account'

# 3. Evara brain
$isRepo = Test-Path (Join-Path $Brain '.git')
$branch = $null; $local = $null; $remote = $null
if ($isRepo) {
  $branch = git -C $Brain rev-parse --abbrev-ref HEAD 2>$null
  $local  = git -C $Brain rev-parse --short HEAD 2>$null
  git -C $Brain fetch -q origin 2>$null
  $remote = git -C $Brain rev-parse --short "origin/$branch" 2>$null
}
Add-Result 'Evara brain' 'Brain folder' $isRepo $Brain "git clone -b stable https://github.com/evara-ai-lab/evara-brain $Brain"
Add-Result 'Evara brain' 'Branch' ($branch -eq 'stable' -or $branch -eq 'main') $branch "git -C $Brain checkout stable"
$upToDate = $isRepo -and $remote -and ($local -eq $remote)
$verText = if ($remote) { "local $local / latest $remote" } else { $local }
Add-Result 'Evara brain' 'Up to date' $upToDate $verText "git -C $Brain pull --ff-only"
Add-Result 'Evara brain' 'CORE.md' (Test-Path (Join-Path $Brain 'CORE.md')) $null 'Re-clone the brain'

$lessons = @(Get-ChildItem (Join-Path $Brain 'knowledge\lessons') -Recurse -Filter *.md -ErrorAction SilentlyContinue).Count
Add-Result 'Evara brain' 'Approved lessons' ($lessons -gt 0) "$lessons lesson(s)" 'Pull the latest brain'

# 4. Claude Code plugins
$pluginFiles = @(
  (Join-Path $claudeDir 'plugins\installed_plugins.json'),
  (Join-Path $claudeDir 'settings.json')
)
$hasCore = $false
foreach ($f in $pluginFiles) { if ((Test-Path $f) -and (Select-String -Path $f -Pattern 'evara-core' -Quiet)) { $hasCore = $true } }
Add-Result 'Plugins' 'evara-core' $hasCore $null 'In claude:  /plugin marketplace add evara-ai-lab/evara-brain   then   /plugin install evara-core@evara'

# 5. Files and folders
Add-Result 'Files' 'Google Drive (Shared drives)' (Test-Path $Drive) $Drive 'Install Google Drive for desktop and sign in with the company account'
Add-Result 'Files' 'Lessons inbox' (Test-Path $Inbox) $Inbox "New-Item -ItemType Directory $Inbox" -Optional

# 6. MCP servers (Claude Desktop)
$cfg = Join-Path $env:APPDATA 'Claude\claude_desktop_config.json'
if (-not (Test-Path $cfg)) {
  $cfg = Get-ChildItem "$env:LOCALAPPDATA\Packages\Claude_*\LocalCache\Roaming\Claude\claude_desktop_config.json" -ErrorAction SilentlyContinue | Select-Object -First 1 -ExpandProperty FullName
}
$servers = @()
if ($cfg -and (Test-Path $cfg)) {
  try { $servers = @((Get-Content $cfg -Raw | ConvertFrom-Json).mcpServers.PSObject.Properties.Name) } catch {}
}
foreach ($s in @('p6xer','sketchup','pyrevit','AUTOM8LABS_Revit','AUTOM8LABS_AutoCAD','AUTOM8LABS_Navisworks')) {
  Add-Result 'MCP servers' $s ($servers -contains $s) $null 'Paste config/mcp-setup-prompt.md into claude' -Optional
}

# ---------- print ----------
$colors = @{ OK='Green'; MISSING='Red'; OPTIONAL='DarkYellow' }
$marks  = @{ OK='[ OK ]'; MISSING='[ !! ]'; OPTIONAL='[ -- ]' }
foreach ($g in ($results | Select-Object -ExpandProperty Group -Unique)) {
  Write-Host "  $g" -ForegroundColor White
  foreach ($r in ($results | Where-Object Group -eq $g)) {
    $line = "    {0} {1,-28} {2}" -f $marks[$r.State], $r.Name, $r.Detail
    Write-Host $line -ForegroundColor $colors[$r.State]
  }
  Write-Host ""
}

$missing = @($results | Where-Object State -eq 'MISSING')
$okCount = @($results | Where-Object State -eq 'OK').Count
Write-Host ("  {0} OK  ·  {1} missing  ·  {2} optional" -f $okCount, $missing.Count, @($results | Where-Object State -eq 'OPTIONAL').Count) -ForegroundColor White

if ($missing.Count -gt 0) {
  Write-Host ""
  Write-Host "  How to fix:" -ForegroundColor Yellow
  foreach ($m in $missing) { Write-Host ("    - {0}: {1}" -f $m.Name, $m.Fix) -ForegroundColor Yellow }
} else {
  Write-Host ""
  Write-Host "  Everything required is ready." -ForegroundColor Green
}
Write-Host ""

if ($Report) {
  $file = Join-Path ([Environment]::GetFolderPath('Desktop')) 'Evara-Status.txt'
  $results | Format-Table Group, Name, State, Detail -AutoSize | Out-String -Width 200 | Set-Content -Path $file -Encoding UTF8
  Write-Host "  Saved: $file  (send it to the admin if you need help)" -ForegroundColor DarkGray
  Write-Host ""
}
