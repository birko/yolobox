<#
.SYNOPSIS
  Build and (re)deploy yolobox with WSL containers (wslc) instead of docker compose.

.DESCRIPTION
  Mirrors docker-compose.yml: same Dockerfile, build args, env vars, ports and
  /workspace mount. SSH is published on 33333 by default.
  Put this file in the yolobox repo root, next to Dockerfile and .env.

  Settings come from .env.wsl (override with -EnvFile): shell env var > env file > default.

.EXAMPLE
  .\yolobox-wslc.ps1              # build image if missing, recreate container
  .\yolobox-wslc.ps1 -Build       # force image rebuild
  .\yolobox-wslc.ps1 -Connect     # deploy, then ssh in (with the browser stack, also tunnels its view)
  .\yolobox-wslc.ps1 -Down        # stop and remove container (workspace is kept)
  .\yolobox-wslc.ps1 -SkipWslConfig  # don't create/check %USERPROFILE%\.wslconfig
#>
[CmdletBinding()]
param(
    [string]$EnvFile = '.env.wsl',
    [int]$HostPort,                # SSH -> container :22   (default: HOST_PORT, else 33333)
    [int]$AppPort,                 # app -> container :3000 (default: APP_PORT, else 4444)
    [int]$BrowserPort,             # -Connect tunnels this local port to the browser view (default: BROWSER_PORT, else 6080)
    [string]$ContainerName,
    [string]$WorkspacePath,
    [string]$Image,
    [switch]$Build,
    [switch]$Connect,
    [switch]$Down,
    [switch]$SkipWslConfig
)

$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot

if (-not (Get-Command wslc -ErrorAction SilentlyContinue)) {
    throw "wslc not found. Run 'wsl --update' (WSL 2.9.3+ required)."
}

# --- settings: env var > env file > default --------------------------------------
$dotEnv = @{}
if (Test-Path -LiteralPath $EnvFile) {
    foreach ($line in Get-Content -LiteralPath $EnvFile) {
        $t = $line.Trim()
        if (-not $t -or $t.StartsWith('#') -or -not $t.Contains('=')) { continue }
        $k, $v = $t.Split('=', 2)
        $dotEnv[$k.Trim()] = $v.Trim().Trim('"').Trim("'")
    }
} else {
    Write-Warning "$EnvFile not found, using built-in defaults."
}
function Get-Setting([string]$Key, [string]$Default = '') {
    $e = [Environment]::GetEnvironmentVariable($Key)
    if ($e) { return $e }
    if ($dotEnv.ContainsKey($Key) -and $dotEnv[$Key]) { return $dotEnv[$Key] }
    return $Default
}

if (-not $HostPort)      { $HostPort      = [int](Get-Setting 'HOST_PORT' '33333') }
if (-not $AppPort)       { $AppPort       = [int](Get-Setting 'APP_PORT'  '4444') }
if (-not $BrowserPort)   { $BrowserPort   = [int](Get-Setting 'BROWSER_PORT' '6080') }
if (-not $ContainerName) { $ContainerName = Get-Setting 'CONTAINER_NAME' 'wsl-yolo-claudecode' }
if (-not $Image)         { $Image         = Get-Setting 'DOCKER_IMAGE'   'wsl-yoloimage' }
if (-not $WorkspacePath) {
    $WorkspacePath = Get-Setting 'WORKSPACE_PATH' (Join-Path $env:USERPROFILE "workspace\$ContainerName")
}
$YoloUser = Get-Setting 'YOLO_USERNAME' 'yolo'

# --- helpers --------------------------------------------------------------------
function Invoke-Wslc {
    & wslc @args
    if ($LASTEXITCODE -ne 0) { throw "wslc $($args -join ' ') failed (exit $LASTEXITCODE)" }
}
# Windows PowerShell 5.1 turns redirected stderr of native commands into errors,
# which $ErrorActionPreference = 'Stop' then throws. Run "quiet" calls with Continue.
function Invoke-Quiet {
    $ErrorActionPreference = 'Continue'
    $cmd, $rest = $args
    $out = & $cmd @rest 2>&1 | ForEach-Object { "$_" }
    $global:LASTEXITCODE = $LASTEXITCODE
    return ($out -join "`n")
}
function Test-Wslc { Invoke-Quiet wslc @args | Out-Null; return ($LASTEXITCODE -eq 0) }

function Remove-Box {
    if (Test-Wslc container inspect $ContainerName) {
        Write-Host "Removing existing container '$ContainerName'..."
        Invoke-Quiet wslc container stop $ContainerName | Out-Null
        if (-not (Test-Wslc container remove $ContainerName)) {
            Invoke-Wslc container rm $ContainerName
        }
    }
}

# wslc is young; only pass flags this installed version actually supports
$buildHelp = Invoke-Quiet wslc build --help
$runHelp   = Invoke-Quiet wslc run --help

# --- down -----------------------------------------------------------------------
if ($Down) { Remove-Box; Write-Host "Done. Workspace kept at $WorkspacePath"; return }

# --- .wslconfig: mirrored networking so `localhost` inside WSL distros reaches -----
#     the ports wslc publishes on Windows' 127.0.0.1 (does not affect wslc itself)
if (-not $SkipWslConfig) {
    $wslConfig = Join-Path $env:USERPROFILE '.wslconfig'
    if (-not (Test-Path -LiteralPath $wslConfig)) {
        Set-Content -LiteralPath $wslConfig -Encoding ASCII -Value "[wsl2]`r`nnetworkingMode=mirrored"
        Write-Host "Created $wslConfig with networkingMode=mirrored."
        $answer = Read-Host "WSL must restart to apply it (closes all open WSL distros). Run 'wsl --shutdown' now? [y/N]"
        if ($answer -match '^(y|yes)$') {
            wsl --shutdown
            Start-Sleep -Seconds 3
        } else {
            Write-Host "OK. Later run 'wsl --shutdown' and then this script again."
        }
    } elseif (-not (Select-String -LiteralPath $wslConfig -Pattern '^\s*networkingMode\s*=\s*mirrored' -Quiet)) {
        Write-Warning ("$wslConfig exists without networkingMode=mirrored, so 'localhost' in a WSL distro " +
                       "won't reach port $HostPort. Add it under [wsl2] yourself, or use -SkipWslConfig to hide this.")
    }
}

# --- build ----------------------------------------------------------------------
if ($Build -or -not (Test-Wslc image inspect $Image)) {
    Write-Host "Building image '$Image'..."
    $b = @('build', '-t', $Image)
    if ($buildHelp -match '--file')      { $b += '-f', 'Dockerfile' }
    if ($buildHelp -match '--build-arg') {
        $b += '--build-arg', "USERNAME=$YoloUser"
        $b += '--build-arg', "GITHUB_USERNAME=$(Get-Setting 'GITHUB_USERNAME')"
        $b += '--build-arg', "INSTALL_PI=$(Get-Setting 'INSTALL_PI' 'true')"
        $b += '--build-arg', "INSTALL_BROWSER=$(Get-Setting 'INSTALL_BROWSER' 'false')"
        # optional: only passed when set, otherwise the Dockerfile defaults apply
        foreach ($k in 'PI_SUBAGENTS_REPO', 'PI_SUBAGENTS_REF', 'PI_SEARXNG_REPO', 'PI_SEARXNG_REF', 'PLAYWRIGHT_VERSION', 'PLAYWRIGHT_MCP_VERSION', 'CHROME_DEVTOOLS_MCP_VERSION') {
            $v = Get-Setting $k
            if ($v) { $b += '--build-arg', "$k=$v" }
        }
        # Host user's IDs baked into the image, as docker-compose.yml does (HOST_UID -> USER_UID).
        foreach ($pair in @(@('HOST_UID', 'USER_UID'), @('HOST_GID', 'USER_GID'))) {
            $v = Get-Setting $pair[0]
            if ($v) { $b += '--build-arg', "$($pair[1])=$v" }
        }
    } else {
        Write-Warning "This wslc has no --build-arg; Dockerfile ARG defaults will be used."
    }
    Invoke-Wslc @b .
}

# --- run ------------------------------------------------------------------------
$WorkspacePath = $WorkspacePath.TrimEnd('\', '/')                 # "...workspaces\" -> "...workspaces"
New-Item -ItemType Directory -Force -Path $WorkspacePath | Out-Null
$wsMount = (Resolve-Path -LiteralPath $WorkspacePath).Path -replace '\\', '/'   # wslc wants forward slashes

Remove-Box

$r = @('run', '-d', '--name', $ContainerName)
if ($runHelp -match '--hostname') { $r += '--hostname', $ContainerName }
$r += '-p', "${HostPort}:22", '-p', "${AppPort}:3000"
$r += '-v', "${wsMount}:/workspace"

# Runtime env vars read by the yolobox entrypoint (empty ones are skipped)
$runtimeVars = @(
    'HOST_UID', 'HOST_GID',
    'LLM_ENDPOINT', 'LLM_API_KEY', 'LLM_API',
    'SEARXNG_URL',
    'CLAUDE_LOCAL_LLM', 'CLAUDE_BASE_URL', 'CLAUDE_AUTH_TOKEN', 'CLAUDE_MODEL',
    'LIFECYCLE_SKILLS', 'LIFECYCLE_SKILLS_REPO', 'LIFECYCLE_SKILLS_REF'
)
foreach ($k in $runtimeVars) {
    $v = Get-Setting $k
    if (-not $v) { continue }
    $v = $v -replace 'host\.docker\.internal', 'host.wslc.internal'   # Docker host alias -> wslc
    $r += '-e', "$k=$v"
}
$r += $Image

Write-Host "Starting '$ContainerName' (workspace: $wsMount)..."
Invoke-Wslc @r

# --- wait for sshd ----------------------------------------------------------------
# The published port accepts connections as soon as the container runs, while the entrypoint is still
# working and sshd is not up; those connections are dropped. Only sshd's greeting line means ready.
function Test-SshGreeting([int]$Port) {
    $tcp = [Net.Sockets.TcpClient]::new()
    try {
        if (-not $tcp.ConnectAsync('127.0.0.1', $Port).Wait(1000)) { return $false }
        $stream = $tcp.GetStream()
        $stream.ReadTimeout = 2000
        $buf = [byte[]]::new(64)
        $n = $stream.Read($buf, 0, $buf.Length)
        return $n -ge 4 -and [Text.Encoding]::ASCII.GetString($buf, 0, 4) -eq 'SSH-'
    } catch {
        return $false
    } finally {
        $tcp.Dispose()
    }
}

$sshWaitSeconds = 180   # a first start clones the lifecycle skills and refreshes pi before sshd starts
$ready = $false
$deadline = (Get-Date).AddSeconds($sshWaitSeconds)
Write-Host "Waiting for SSH on port $HostPort (the box finishes its start-up first)..."
while (-not $ready -and (Get-Date) -lt $deadline) {
    $ready = Test-SshGreeting $HostPort
    if (-not $ready) { Start-Sleep -Seconds 1 }
}
if (-not $ready) {
    Write-Warning "SSH did not answer on $HostPort within $sshWaitSeconds s. Check: wslc container logs $ContainerName"
}

# new container = new host key; drop the stale localhost entry
if (Get-Command ssh-keygen -ErrorAction SilentlyContinue) {
    Invoke-Quiet ssh-keygen -R "[localhost]:$HostPort" | Out-Null
}

# With the browser stack, the SSH session also carries the browser view (noVNC, 6080 in the box),
# which is never published as a port.
$sshArgs = @('-p', $HostPort)
if ((Get-Setting 'INSTALL_BROWSER' 'false') -eq 'true') { $sshArgs += '-L', "${BrowserPort}:localhost:6080" }

Write-Host ""
Write-Host "Ready:  ssh $($sshArgs -join ' ') $YoloUser@localhost"
if ($sshArgs -contains '-L') {
    Write-Host "Browser view (once the browser runs):  http://localhost:$BrowserPort/vnc.html?autoconnect=true&resize=scale"
}
Write-Host "Shell without SSH:  wslc exec -it $ContainerName su - $YoloUser"

if ($Connect) {
    if ($ready) { & ssh -o StrictHostKeyChecking=accept-new @sshArgs "$YoloUser@localhost" }
    else { Write-Warning "Not connecting: SSH is not ready. Run the Ready line above once the logs show the box has started." }
}
