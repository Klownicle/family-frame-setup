#requires -Version 7.0
<#
Reads one explicitly selected USB frame via an already running loopback ADB server.
Makes no device configuration changes. Start ADB in normal Windows PowerShell first.
Factory su is used only to run id. Raw evidence stays in ignored diagnostics/.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)][ValidatePattern('^[A-Za-z0-9._-]+$')][string]$Serial,
    [string]$AdbPath = 'C:\DevTools\android-sdk\platform-tools\adb.exe',
    [string]$OutputRoot = (Join-Path $PSScriptRoot '..\diagnostics'),
    [ValidateRange(5,60)][int]$TimeoutSeconds = 15
)
$ErrorActionPreference = 'Stop'
if (-not (Test-Path -LiteralPath $AdbPath -PathType Leaf)) { throw "ADB not found: $AdbPath" }

function Invoke-AdbRead {
    param([string[]]$AdbArguments)
    $AdbArguments = @('-H','127.0.0.1','-P','5037') + $AdbArguments
    $start = [Diagnostics.ProcessStartInfo]::new()
    $start.FileName = $AdbPath
    $start.UseShellExecute = $false
    $start.CreateNoWindow = $true
    $start.RedirectStandardOutput = $true
    $start.RedirectStandardError = $true
    foreach ($argument in $AdbArguments) { $start.ArgumentList.Add($argument) }
    $process = [Diagnostics.Process]::new()
    $process.StartInfo = $start
    try {
        [void]$process.Start()
        $stdout = $process.StandardOutput.ReadToEndAsync()
        $stderr = $process.StandardError.ReadToEndAsync()
        $timedOut = -not $process.WaitForExit($TimeoutSeconds * 1000)
        if ($timedOut) { $process.Kill($true); $process.WaitForExit() }
        [pscustomobject]@{
            Arguments = $AdbArguments
            ExitCode = $process.ExitCode
            TimedOut = $timedOut
            Stdout = $stdout.GetAwaiter().GetResult()
            Stderr = $stderr.GetAwaiter().GetResult()
            RecordedUtc = [DateTimeOffset]::UtcNow.ToString('o')
        }
    } finally { $process.Dispose() }
}

# -d refuses network transports and multiple USB devices. Serial must also match.
$identity = Invoke-AdbRead @('-d','get-serialno')
if ($identity.TimedOut -or $identity.ExitCode -ne 0 -or $identity.Stdout.Trim() -ne $Serial) {
    throw "Expected exactly one authorized USB device matching the requested serial. $($identity.Stderr.Trim())"
}
$stamp = [DateTimeOffset]::UtcNow.ToString('yyyyMMddTHHmmssZ')
$runDirectory = Join-Path $OutputRoot ('phase1-' + $stamp + '-' + [Guid]::NewGuid().ToString('N').Substring(0,6))
[void](New-Item -ItemType Directory -Path $runDirectory -Force)
$records = [Collections.Generic.List[object]]::new()

function Save-Probe {
    param([string]$Name, [string[]]$Arguments)
    $result = Invoke-AdbRead $Arguments
    $records.Add([pscustomobject]@{ Name = $Name; Result = $result })
    $file = Join-Path $runDirectory (('{0:D3}-{1}.txt' -f $records.Count,$Name))
    @("Recorded UTC: $($result.RecordedUtc)","Command: adb $($result.Arguments -join ' ')","Exit: $($result.ExitCode); Timed out: $($result.TimedOut)",'STDOUT:', $result.Stdout,'STDERR:', $result.Stderr) | Set-Content -LiteralPath $file -Encoding utf8
    Write-Host ("{0}: exit={1}, timeout={2}" -f $Name,$result.ExitCode,$result.TimedOut)
    # Persist incrementally so interrupted sessions retain their evidence.
    ConvertTo-Json -InputObject $records.ToArray() -Depth 8 | Set-Content -LiteralPath (Join-Path $runDirectory 'results.json') -Encoding utf8
    if ($result.TimedOut -or $result.Stderr -match 'device .*not found|device offline|device unauthorized|device still authorizing|no devices/emulators found|more than one device|error: closed|protocol fault|cannot connect to daemon|failed to check server version') {
        throw "Collection interrupted at $Name. Partial evidence retained in $runDirectory. Check USB power/authorization before rerunning."
    }
    return $result
}

[void](Save-Probe 'adb-version' @('version'))
[void](Save-Probe 'adb-devices' @('devices','-l'))
$properties = @(
    'ro.product.model','ro.product.brand','ro.product.manufacturer',
    'ro.product.name','ro.product.device','ro.board.platform','ro.product.board',
    'ro.hardware','ro.boot.hardware','ro.product.cpu.abi','ro.product.cpu.abilist',
    'ro.product.cpu.abilist32','ro.product.cpu.abilist64',
    'ro.build.version.release','ro.build.version.sdk','ro.build.version.security_patch',
    'ro.build.display.id','ro.build.fingerprint','ro.build.date.utc',
    'ro.bootloader','ro.boot.verifiedbootstate','ro.boot.flash.locked',
    'ro.boot.vbmeta.device_state','ro.boot.veritymode','ro.secure','ro.debuggable',
    'ro.adb.secure','service.adb.tcp.port','persist.adb.tcp.port','persist.adb.tls_server.enable',
    'sys.usb.config','persist.sys.usb.config','sys.usb.state','persist.service.adb.enable'
)
foreach ($property in $properties) {
    [void](Save-Probe $property @('-s',$Serial,'shell','getprop',$property))
}
$probes = [ordered]@{
    'kernel' = 'uname -a'
    'uptime-start' = 'cat /proc/uptime'
    'cpuinfo' = 'cat /proc/cpuinfo'
    'meminfo' = 'cat /proc/meminfo'
    'device-tree-model' = 'cat /proc/device-tree/model'
    'device-tree-compatible' = 'cat /proc/device-tree/compatible'
    'soc-identity' = 'cat /sys/devices/soc0/machine /sys/devices/soc0/family /sys/devices/soc0/soc_id'
    'storage-human' = 'df -h'
    'storage-kib' = 'df -k'
    'partitions' = 'cat /proc/partitions'
    'mtd' = 'cat /proc/mtd'
    'partition-names' = 'ls -l /dev/block/by-name'
    'platform-partition-names' = 'ls -l /dev/block/platform/*/by-name'
    'block-devices' = 'ls -l /dev/block'
    'mounts' = 'cat /proc/mounts'
    'partition-sector-layout' = 'for p in /sys/class/block/*; do echo "DEVICE=$p"; for f in start size queue/logical_block_size; do echo "FIELD=$f"; if [ -r "$p/$f" ]; then cat "$p/$f"; else echo "MISSING_OR_UNREADABLE"; fi; done; done'
    'display-size' = 'wm size'
    'display-density' = 'wm density'
    'selinux' = 'getenforce'
    'shell-identity' = 'id'
    'su-location' = 'which su'
    'webview' = 'dumpsys webviewupdate'
    'packages-all' = 'pm list packages -f'
    'packages-system' = 'pm list packages -s -f'
    'packages-third-party' = 'pm list packages -3 -f'
    'packages-disabled' = 'pm list packages -d'
    'tcp-listeners' = 'ss -lnt'
    'netstat-listeners' = 'netstat -lnt'
    'proc-net-tcp' = 'cat /proc/net/tcp /proc/net/tcp6'
}
foreach ($probe in $probes.GetEnumerator()) {
    [void](Save-Probe $probe.Key @('-s',$Serial,'shell',$probe.Value))
}
$root = Save-Probe 'factory-root-su-0' @('-s',$Serial,'shell','su 0 id')
if ($root.ExitCode -ne 0 -or $root.Stdout -notmatch '\buid=0\(root\)') {
    [void](Save-Probe 'factory-root-su-c' @('-s',$Serial,'shell','su -c id'))
}
[void](Save-Probe 'uptime-end' @('-s',$Serial,'shell','cat /proc/uptime'))
[void](Save-Probe 'adb-devices-end' @('devices','-l'))
Get-ChildItem -LiteralPath $runDirectory -File | Where-Object Name -ne 'SHA256SUMS.txt' | Sort-Object Name | ForEach-Object {
    '{0}  {1}' -f (Get-FileHash -LiteralPath $_.FullName -Algorithm SHA256).Hash.ToLowerInvariant(),$_.Name
} | Set-Content -LiteralPath (Join-Path $runDirectory 'SHA256SUMS.txt') -Encoding utf8
Write-Host "Evidence saved: $runDirectory"
Write-Host 'Collection alone does not complete Phase 1. Review failed/empty probes and hardware comparison.'
