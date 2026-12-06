#requires -Version 7.0
<#
Read-only USB/power inventory for the identified stock frame.
Uses the existing loopback ADB server. Never changes roles, regulators,
properties, mounts or firmware. No controller register dumps are read.
Raw evidence can contain device identifiers and stays in ignored diagnostics/.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)][ValidatePattern('^[A-Za-z0-9._-]+$')][string]$Serial,
    [string]$AdbPath = 'C:\DevTools\android-sdk\platform-tools\adb.exe',
    [string]$OutputRoot = (Join-Path $PSScriptRoot '..\diagnostics'),
    [ValidateRange(5,30)][int]$TimeoutSeconds = 15,
    [ValidateSet('inventory','detail')][string]$Stage = 'inventory'
)
$ErrorActionPreference = 'Stop'
function Invoke-Read([string[]]$Arguments) {
    $start = [Diagnostics.ProcessStartInfo]::new()
    $start.FileName = $AdbPath
    $start.UseShellExecute = $false
    $start.CreateNoWindow = $true
    $start.RedirectStandardOutput = $true
    $start.RedirectStandardError = $true
    foreach ($arg in (@('-H','127.0.0.1','-P','5037') + $Arguments)) {
        $start.ArgumentList.Add($arg)
    }
    $process = [Diagnostics.Process]::new()
    $process.StartInfo = $start
    try {
        [void]$process.Start()
        $stdout = $process.StandardOutput.ReadToEndAsync()
        $stderr = $process.StandardError.ReadToEndAsync()
        $timedOut = -not $process.WaitForExit($TimeoutSeconds * 1000)
        if ($timedOut) { $process.Kill($true); $process.WaitForExit() }
        [pscustomobject]@{
            Arguments=$Arguments; ExitCode=$process.ExitCode; TimedOut=$timedOut
            Stdout=$stdout.GetAwaiter().GetResult(); Stderr=$stderr.GetAwaiter().GetResult()
            RecordedUtc=[DateTimeOffset]::UtcNow.ToString('o')
        }
    } finally { $process.Dispose() }
}
$usb = Invoke-Read @('-d','get-serialno')
if ($usb.TimedOut -or $usb.ExitCode -ne 0 -or $usb.Stdout.Trim() -ne $Serial) {
    throw 'Expected exactly one authorized USB target matching the supplied serial.'
}
$identity = Invoke-Read @('-s',$Serial,'shell','getprop ro.build.fingerprint')
if ($identity.TimedOut -or $identity.ExitCode -ne 0 -or $identity.Stdout.Trim() -ne 'rockchip/rk3326_go/rk3326_go:8.1.0/OC/025023:user/release-keys') {
    throw "Firmware identity not verified: exit=$($identity.ExitCode), timeout=$($identity.TimedOut), stdout=$($identity.Stdout.Trim()), stderr=$($identity.Stderr.Trim())"
}
$root = Invoke-Read @('-s',$Serial,'shell','su 0 id')
if ($root.TimedOut -or $root.ExitCode -ne 0 -or $root.Stdout -notmatch '\buid=0\(root\)') {
    throw 'Factory root read access unavailable.'
}
$runDirectory = Join-Path $OutputRoot ('usb-power-' + $Stage + '-' + [DateTimeOffset]::UtcNow.ToString('yyyyMMddTHHmmssZ'))
[void](New-Item -ItemType Directory -Path $runDirectory)
$probes = [ordered]@{
    'android-usb-properties' = 'getprop sys.boot_completed; getprop sys.usb.config; getprop sys.usb.state; getprop persist.sys.usb.config; getprop service.adb.tcp.port; getprop persist.adb.tcp.port; uname -a'
    # Allow only known scalar state fields; never copy authorization keys or accessories.
    'framework-usb' = 'dumpsys usb | grep -E "^[[:space:]]*(mCurrentFunctions|mCurrentFunctionsApplied|mConnected|mConfigured|mHostConnected|mSourcePower|mSinkPower|mUsbCharging|mUsbDataUnlocked)[=:]"'
    'features' = 'pm list features'
    'usb-class-inventory' = 'ls -ld /sys/class/typec /sys/class/dual_role_usb /sys/class/usb_role /sys/class/extcon /sys/class/udc /sys/class/power_supply; ls -l /sys/class/udc'
    'extcon-state' = 'for d in /sys/class/extcon/*; do [ -e "$d" ] || continue; echo "NODE=$d"; for f in name state; do [ -r "$d/$f" ] && { echo "FIELD=$f"; cat "$d/$f"; }; done; done'
    'controller-bindings' = 'for d in /sys/bus/platform/devices/*usb* /sys/bus/platform/devices/*phy* /sys/bus/platform/devices/*typec* /sys/bus/platform/devices/*fusb* /sys/bus/platform/devices/*tcpc*; do [ -e "$d" ] || continue; echo "NODE=$d"; ls -ld "$d/driver" "$d/of_node"; done'
    'usb-device-inventory' = 'for d in /sys/bus/usb/devices/*; do [ -e "$d" ] || continue; echo "NODE=$d"; for f in product manufacturer idVendor idProduct speed bDeviceClass bMaxPower; do [ -r "$d/$f" ] && { echo "FIELD=$f"; cat "$d/$f"; }; done; done'
    'power-supplies' = 'for d in /sys/class/power_supply/*; do [ -e "$d" ] || continue; echo "NODE=$d"; for f in type online status present usb_type current_max voltage_max voltage_now current_now; do [ -r "$d/$f" ] && { echo "FIELD=$f"; cat "$d/$f"; }; done; done'
    'dt-node-inventory' = 'find /sys/firmware/devicetree/base -type d'
    'dt-usb-property-locations' = 'find /sys/firmware/devicetree/base -type f | grep -E "/(dr_mode|usb-role-switch|power-role|data-role|try-power-role|typec-power-opmode|extcon|vbus-supply|phy-supply|otg-vbus-gpios|vbus-detect-gpios|rockchip,usbgrf|rockchip,grf|id-gpios|vbus-gpios)$"'
    'kernel-config' = 'if [ -r /proc/config.gz ]; then gzip -dc /proc/config.gz; else echo CONFIG_GZ_UNAVAILABLE; fi'
    'usb-kernel-log' = 'dmesg | grep -iE "usb|dwc|typec|type-c|tcpc|tcpci|fusb|vbus|extcon|otg|charger|power delivery"'
}
if ($Stage -eq 'detail') {
    # Paths follow the controller/PHY inventory of this exact guarded firmware.
    $probes = [ordered]@{
        'dt-usb-nodes-hex' = 'for d in /sys/firmware/devicetree/base/usb@ff300000 /sys/firmware/devicetree/base/usb@ff340000 /sys/firmware/devicetree/base/usb@ff350000 /sys/firmware/devicetree/base/syscon@ff2c0000/usb2-phy@100 /sys/firmware/devicetree/base/syscon@ff2c0000/usb2-phy@100/otg-port /sys/firmware/devicetree/base/syscon@ff2c0000/usb2-phy@100/host-port /sys/firmware/devicetree/base/i2c@ff180000/pmic@20 /sys/firmware/devicetree/base/i2c@ff180000/pmic@20/charger; do [ -d "$d" ] || continue; for p in "$d"/*; do [ -f "$p" ] || continue; printf "PATH=%s\n" "$p"; od -An -tx1 "$p"; done; done'
        # A single read-only archive avoids hundreds of per-property process launches.
        # Base64 preserves binary cells across the text transport; no archive is written on-device.
        'dt-tree-tar-base64' = 'set -o pipefail; tar -C /sys/firmware/devicetree/base -cf - . | base64'
        'i2c-bindings' = 'for d in /sys/bus/i2c/devices/*; do [ -e "$d" ] || continue; echo "NODE=$d"; for f in name modalias; do [ -r "$d/$f" ] && { echo "FIELD=$f"; cat "$d/$f"; }; done; ls -ld "$d/driver" "$d/of_node"; done'
        'phy-mode-and-udc-state' = 'p=/sys/bus/platform/devices/ff2c0000.syscon:usb2-phy@100/otg_mode; echo "PATH=$p"; if [ -r "$p" ]; then cat "$p"; else echo UNAVAILABLE; fi; for f in state current_speed maximum_speed is_a_peripheral is_otg a_hnp_support b_hnp_enable a_alt_hnp_support; do p=/sys/class/udc/ff300000.usb/$f; if [ -r "$p" ]; then echo "PATH=$p"; cat "$p"; fi; done'
        'regulator-state' = 'for d in /sys/class/regulator/*; do [ -e "$d" ] || continue; echo "NODE=$d"; for f in name state num_users microvolts type; do [ -r "$d/$f" ] && { echo "FIELD=$f"; cat "$d/$f"; }; done; done'
        'usb-state-end' = 'cat /sys/class/extcon/extcon1/state; getprop sys.boot_completed; getprop sys.usb.state'
    }
}
$records = [Collections.Generic.List[object]]::new()
foreach ($probe in $probes.GetEnumerator()) {
    # The fixed commands contain no single quotes; preserve their remote shell syntax.
    if ($probe.Value.Contains("'")) { throw 'Unexpected quoting in a fixed probe.' }
    $result = Invoke-Read @('-s',$Serial,'shell',("su 0 sh -c '" + $probe.Value + "'"))
    $records.Add([pscustomobject]@{Name=$probe.Key;Result=$result})
    $result.Stdout | Set-Content -LiteralPath (Join-Path $runDirectory ($probe.Key+'.txt')) -Encoding utf8
    $records.ToArray() | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath (Join-Path $runDirectory 'results.json') -Encoding utf8
    Write-Host "$($probe.Key): exit=$($result.ExitCode), timeout=$($result.TimedOut)"
    if ($result.ExitCode -ne 0) { Write-Warning "Probe $($probe.Key) returned a nonzero exit; review its private result before interpreting it." }
    if ($result.TimedOut -or $result.Stderr -match 'device .*not found|device offline|device unauthorized|cannot connect to daemon|protocol fault|error: closed') {
        throw "Collection interrupted; private evidence retained at $runDirectory"
    }
}
Get-ChildItem -LiteralPath $runDirectory -File | Sort-Object Name | ForEach-Object {
    '{0}  {1}' -f (Get-FileHash -LiteralPath $_.FullName -Algorithm SHA256).Hash.ToLowerInvariant(),$_.Name
} | Set-Content -LiteralPath (Join-Path $runDirectory 'SHA256SUMS.txt') -Encoding utf8
Write-Host "Evidence saved: $runDirectory"
