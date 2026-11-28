param(
    [string]$InstancePath = (Join-Path $env:APPDATA 'FreesmLauncher\instances\Hollowforge-0.9.0-beta'),
    [string]$PackUrl = 'https://raw.githubusercontent.com/Llirkit/hollowforge-packwiz/refs/heads/main/pack.toml'
)
$ErrorActionPreference = 'Stop'
if ($PackUrl -notmatch '^https://') { throw 'The pack URL must use HTTPS.' }
if (Get-Process -Name 'freesmlauncher' -ErrorAction SilentlyContinue) {
    throw 'Close Freesm Launcher and Minecraft, then run this script again.'
}
$instanceRoot = (Resolve-Path -LiteralPath $InstancePath).Path
$cfgPath = Join-Path $instanceRoot 'instance.cfg'
$components = Get-Content -LiteralPath (Join-Path $instanceRoot 'mmc-pack.json') -Raw -Encoding UTF8 | ConvertFrom-Json
$mc = $components.components | Where-Object uid -eq 'net.minecraft'
$neo = $components.components | Where-Object uid -eq 'net.neoforged'
if ($mc.version -ne '1.21.1' -or $neo.version -ne '21.1.267') {
    throw 'This updater requires Hollowforge with Minecraft 1.21.1 / NeoForge 21.1.267.'
}
$mcPath = @('minecraft', '.minecraft') | ForEach-Object { Join-Path $instanceRoot $_ } | Where-Object { Test-Path -LiteralPath $_ -PathType Container } | Select-Object -First 1
if (-not $mcPath) { throw 'Minecraft folder was not found in this instance.' }
$mcPath = (Resolve-Path -LiteralPath $mcPath).Path
$runningGames = Get-CimInstance Win32_Process -Filter "Name = 'java.exe' OR Name = 'javaw.exe'" | Where-Object { $_.CommandLine -and $_.CommandLine.Contains($instanceRoot) }
if ($runningGames) { throw 'Minecraft is still running for this instance. Close it first.' }
$cfgText = Get-Content -LiteralPath $cfgPath -Raw -Encoding UTF8
$oldCommand = [regex]::Match($cfgText, '(?m)^PreLaunchCommand=(.*)$').Groups[1].Value.Trim()
if ($oldCommand -and $oldCommand -notmatch 'packwiz-installer-bootstrap') {
    throw 'This instance already has a custom pre-launch command. Preserve it before configuring packwiz.'
}
$launcherRoot = Split-Path (Split-Path $instanceRoot -Parent) -Parent
$backupParent = Join-Path $launcherRoot 'packwiz-backups'
$backupName = '{0}-{1}' -f (Split-Path $instanceRoot -Leaf), (Get-Date -Format 'yyyyMMdd-HHmmss-ffff')
$backup = Join-Path $backupParent $backupName
New-Item -ItemType Directory -Path $backup -Force | Out-Null
Copy-Item -LiteralPath $cfgPath -Destination (Join-Path $backup 'instance.cfg')
$modsPath = Join-Path $mcPath 'mods'
New-Item -ItemType Directory -Path $modsPath -Force | Out-Null
Get-ChildItem -LiteralPath $modsPath -File | Select-Object Name,Length | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $backup 'mods-before.json') -Encoding UTF8
$autoPath = Join-Path $mcPath 'automodpack'
$activePath = Join-Path $autoPath 'client\active'
$restored = 0
if (Test-Path -LiteralPath $activePath -PathType Container) {
    $activeRoot = (Resolve-Path -LiteralPath $activePath).Path
    foreach ($file in Get-ChildItem -LiteralPath $activeRoot -File -Recurse -Force) {
        $relative = $file.FullName.Substring($activeRoot.Length + 1)
        $destination = Join-Path $mcPath $relative
        if (Test-Path -LiteralPath $destination) {
            # Local editable configs and player preferences take precedence.
            if ($relative -notlike 'mods\*') { continue }
            if ((Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash -eq (Get-FileHash -LiteralPath $destination -Algorithm SHA256).Hash) { continue }
            $saved = Join-Path (Join-Path $backup 'replaced') $relative
            New-Item -ItemType Directory -Path (Split-Path $saved -Parent) -Force | Out-Null
            Copy-Item -LiteralPath $destination -Destination $saved
        }
        New-Item -ItemType Directory -Path (Split-Path $destination -Parent) -Force | Out-Null
        Copy-Item -LiteralPath $file.FullName -Destination $destination
        if ((Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash -ne (Get-FileHash -LiteralPath $destination -Algorithm SHA256).Hash) { throw "Restored file verification failed: $relative" }
        $restored++
    }
}
foreach ($jar in Get-ChildItem -LiteralPath $modsPath -File -Filter '*automodpack*.jar') {
    Move-Item -LiteralPath $jar.FullName -Destination (Join-Path $backup $jar.Name)
}
if (Test-Path -LiteralPath $autoPath) {
    $resolvedAuto = (Resolve-Path -LiteralPath $autoPath).Path
    $archivePath = [System.IO.Path]::GetFullPath((Join-Path $backup 'automodpack'))
    if ((Split-Path $resolvedAuto -Parent) -ne $mcPath -or (Split-Path $archivePath -Parent) -ne $backup) { throw 'Unexpected AutoModpack archive path.' }
    Move-Item -LiteralPath $resolvedAuto -Destination $archivePath
}
$bootstrap = Join-Path $mcPath 'packwiz-installer-bootstrap.jar'
$bundled = Join-Path $PSScriptRoot 'packwiz-installer-bootstrap.jar'
$expected = 'a8fbb24dc604278e97f4688e82d3d91a318b98efc08d5dbfcbcbcab6443d116c'
if (Test-Path -LiteralPath $bundled) {
    Copy-Item -LiteralPath $bundled -Destination $bootstrap -Force
} elseif (-not (Test-Path -LiteralPath $bootstrap)) {
    Invoke-WebRequest -UseBasicParsing -Uri 'https://github.com/packwiz/packwiz-installer-bootstrap/releases/download/v0.0.3/packwiz-installer-bootstrap.jar' -OutFile $bootstrap
}
if ((Get-FileHash -LiteralPath $bootstrap -Algorithm SHA256).Hash.ToLowerInvariant() -ne $expected) { throw 'Bootstrap checksum mismatch.' }
$javaSetting = [regex]::Match($cfgText, '(?m)^JavaPath=(.*)$').Groups[1].Value.Trim().Trim('"')
$java = $javaSetting -replace 'javaw\.exe$', 'java.exe'
if (-not $java -or -not (Test-Path -LiteralPath $java)) { $java = (Get-Command java -ErrorAction Stop).Source }
Push-Location -LiteralPath $mcPath
try {
    & $java '-jar' $bootstrap '-g' '-s' 'client' $PackUrl
    if ($LASTEXITCODE -ne 0) { throw "packwiz installation failed with exit code $LASTEXITCODE. Retry after fixing the download error." }
} finally { Pop-Location }
function Set-GeneralValue([string]$Text, [string]$Key, [string]$Value) {
    $pattern = '(?m)^' + [regex]::Escape($Key) + '=.*$'
    if ([regex]::IsMatch($Text,$pattern)) { return [regex]::Replace($Text,$pattern,([System.Text.RegularExpressions.MatchEvaluator]{ param($match) "$Key=$Value" })) }
    return $Text.Replace('[General]',("[General]`r`n{0}={1}" -f $Key,$Value))
}
$command = '"$INST_JAVA" -jar "$INST_MC_DIR/packwiz-installer-bootstrap.jar" {0}' -f $PackUrl
# Qt QSettings stores quotes and backslashes with INI escaping.
$encodedCommand = '"' + $command.Replace('\','\\').Replace('"','\"') + '"'
$cfgText = Set-GeneralValue $cfgText 'OverrideCommands' 'true'
$cfgText = Set-GeneralValue $cfgText 'PreLaunchCommand' $encodedCommand
$cfgText | Set-Content -LiteralPath $cfgPath -Encoding UTF8
Write-Output "Configured packwiz for $instanceRoot"
Write-Output "Restored $restored files from AutoModpack. Backup: $backup"
Write-Output 'Open Freesm Launcher and launch Hollowforge as usual.'
