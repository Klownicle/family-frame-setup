#requires -Version 7.0
<# Read-only, best-effort live configuration archive. Not an atomic userdata image. #>
[CmdletBinding()]
param(
    [Parameter(Mandatory)][ValidatePattern('^[A-Za-z0-9._-]+$')][string]$Serial,
    [string]$BackupRoot = 'C:\Frame-Backups',
    [string]$AdbPath = 'C:\DevTools\android-sdk\platform-tools\adb.exe'
)
$ErrorActionPreference = 'Stop'
$expectedFingerprint = 'rockchip/rk3326_go/rk3326_go:8.1.0/OC/025023:user/release-keys'
function New-AdbInfo([string[]]$Arguments) {
    $info = [Diagnostics.ProcessStartInfo]::new($AdbPath)
    $info.UseShellExecute = $false; $info.CreateNoWindow = $true
    $info.RedirectStandardOutput = $true; $info.RedirectStandardError = $true
    foreach ($arg in (@('-H','127.0.0.1','-P','5037') + $Arguments)) { $info.ArgumentList.Add($arg) }
    return $info
}
function Read-AdbText([string[]]$Arguments) {
    $proc = [Diagnostics.Process]::new(); $proc.StartInfo = New-AdbInfo $Arguments
    try {
        [void]$proc.Start()
        $stdout = $proc.StandardOutput.ReadToEndAsync(); $stderr = $proc.StandardError.ReadToEndAsync()
        if (-not $proc.WaitForExit(30000)) { $proc.Kill($true); $proc.WaitForExit(); throw 'Configuration preflight timed out.' }
        $outText = $stdout.GetAwaiter().GetResult(); $errText = $stderr.GetAwaiter().GetResult()
        if ($proc.ExitCode -ne 0) { throw "Configuration preflight failed: $errText" }
        return $outText.Trim()
    } finally { $proc.Dispose() }
}
if ((Read-AdbText @('-d','get-serialno')) -ne $Serial) { throw 'Expected one matching USB frame.' }
if ((Read-AdbText @('-s',$Serial,'shell','getprop ro.build.fingerprint')) -ne $expectedFingerprint) { throw 'Unexpected firmware.' }
$resolvedRoot = [IO.Path]::GetFullPath($BackupRoot)
$repository = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..')).TrimEnd('\')
if ($resolvedRoot -eq $repository -or $resolvedRoot.StartsWith($repository + '\',[StringComparison]::OrdinalIgnoreCase)) { throw 'Backups must be outside the repository.' }
$outputDir = Join-Path $resolvedRoot ('configuration-' + [DateTimeOffset]::UtcNow.ToString('yyyyMMddTHHmmssZ') + '-' + [Guid]::NewGuid().ToString('N').Substring(0,6))
[void](New-Item -ItemType Directory -Path $outputDir)
$paths = @(
    'data/system/packages.xml','data/system/users/0/package-restrictions.xml',
    'data/system/users/0/settings_system.xml','data/system/users/0/settings_secure.xml',
    'data/system/users/0/settings_global.xml','data/property','data/misc/adb/adb_keys',
    'data/misc/wifi/WifiConfigStore.xml','data/data/net.frameo.frame/shared_prefs',
    'data/data/net.frameo.frame/databases'
)
$command = 'su 0 tar -cf - -C / ' + ($paths -join ' ')
$partial = Join-Path $outputDir 'configuration-live.tar.partial'
$proc = [Diagnostics.Process]::new(); $proc.StartInfo = New-AdbInfo @('-s',$Serial,'exec-out',$command)
$dest = [IO.File]::Open($partial,[IO.FileMode]::CreateNew,[IO.FileAccess]::Write,[IO.FileShare]::None)
try {
    [void]$proc.Start()
    $stderr = $proc.StandardError.ReadToEndAsync()
    $copy = $proc.StandardOutput.BaseStream.CopyToAsync($dest)
    if (-not $proc.WaitForExit(30000)) { $proc.Kill($true); $proc.WaitForExit(); throw 'Configuration capture timed out; partial file retained.' }
    [void]$copy.GetAwaiter().GetResult(); $dest.Flush($true)
    $errText = $stderr.GetAwaiter().GetResult()
    if ($proc.ExitCode -ne 0 -or $errText.Trim()) { throw "Configuration capture needs review: $errText" }
} finally { $dest.Dispose(); $proc.Dispose() }
$archive = Join-Path $outputDir 'configuration-live.tar'
# Rename only within the resolved new output directory; no recursive filesystem operation.
Rename-Item -LiteralPath $partial -NewName 'configuration-live.tar'
$hash = (Get-FileHash -LiteralPath $archive -Algorithm SHA256).Hash.ToLowerInvariant()
[ordered]@{
    recorded_utc = [DateTimeOffset]::UtcNow.ToString('o'); fingerprint = $expectedFingerprint
    archive = 'configuration-live.tar'; bytes = (Get-Item -LiteralPath $archive).Length
    sha256 = $hash; requested_paths = $paths
    status = 'captured; archive structure must be checked separately'
    limitations = @('Live files: not an atomic snapshot.','May contain credentials; keep private.','Do not restore wholesale; permissions, ownership and SELinux labels need exact validation.','No photographs or complete userdata image included.')
} | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath (Join-Path $outputDir 'manifest.json') -Encoding utf8
Write-Output "Private live configuration captured: $outputDir"
Write-Output "SHA256: $hash"
