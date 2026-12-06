#requires -Version 7.0
<# App-level reversible firmware-updater policy for the exact inspected frame.
   This does NOT disable Frameo self-updates. Keep the frame offline until that
   separate path is controlled. No firmware, package data, UID firewall or HOME changes.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)][ValidatePattern('^[A-Za-z0-9._-]+$')][string]$Serial,
    [ValidateSet('Disable','Restore')][string]$Mode='Disable',
    [string]$StateFile,
    [string]$AdbPath='C:\DevTools\android-sdk\platform-tools\adb.exe'
)
$ErrorActionPreference='Stop'
$fingerprint='rockchip/rk3326_go/rk3326_go:8.1.0/OC/025023:user/release-keys'
$packages=@('com.adups.fota','android.rockchip.update.service')
$events=[Collections.Generic.List[object]]::new()
$directory=Join-Path $PSScriptRoot ('..\diagnostics\update-policy\'+[DateTimeOffset]::UtcNow.ToString('yyyyMMddTHHmmssfffZ'))
[void](New-Item -ItemType Directory -Force -Path $directory)
function Adb([string[]]$Arguments) {
    $psi=[Diagnostics.ProcessStartInfo]::new($AdbPath)
    $psi.UseShellExecute=$false; $psi.CreateNoWindow=$true
    $psi.RedirectStandardOutput=$true; $psi.RedirectStandardError=$true
    foreach($arg in (@('-H','127.0.0.1','-P','5037')+$Arguments)){$psi.ArgumentList.Add($arg)}
    $p=[Diagnostics.Process]::new(); $p.StartInfo=$psi
    try {
        [void]$p.Start(); $out=$p.StandardOutput.ReadToEndAsync(); $err=$p.StandardError.ReadToEndAsync()
        $timeout=-not $p.WaitForExit(12000)
        if($timeout){$p.Kill($true);$p.WaitForExit()}
        $r=[pscustomobject]@{Arguments=$Arguments;Exit=$p.ExitCode;TimedOut=$timeout;Stdout=$out.GetAwaiter().GetResult().Trim();Stderr=$err.GetAwaiter().GetResult().Trim()}
        $events.Add($r)
        if($timeout -or $r.Exit -ne 0){throw 'ADB operation failed; inspect the private event log.'}
        return $r.Stdout
    } finally {$p.Dispose()}
}
function Shell([string]$Command){return Adb @('-s',$Serial,'shell',$Command)}
function EnabledState([string]$Package){
    $dump=Shell "dumpsys package $Package"
    if($dump -notmatch '(?m)^\s*User 0:.*installed=true.*enabled=(\d+)'){throw "Cannot identify user-0 state: $Package"}
    $state=[int]$Matches[1]
    if($state -notin @(0,1,2,3,4)){throw 'Unexpected enabled state.'}
    return $state
}
function HomeComponent(){
    $result=Shell 'cmd package resolve-activity --components --user 0 -a android.intent.action.MAIN -c android.intent.category.HOME'
    $components=@($result -split '\r?\n' | Where-Object {$_ -match '^[A-Za-z0-9_.]+/[A-Za-z0-9_.$]+$'})
    if($components.Count -ne 1){throw 'HOME must resolve to one activity.'}
    return $components[0]
}
function Assert-OfflineConnectivity([string]$Dump) {
    # Parse the inspected Android 8.1 framework snapshot, not route tables or
    # VALIDATED/INTERNET flags. Even an unvalidated non-VPN network is unsafe.
    $lines=@($Dump -split '\r?\n')
    $starts=@(for($i=0;$i -lt $lines.Count;$i++){if($lines[$i] -ceq 'Current Networks:'){$i}})
    $ends=@(for($i=0;$i -lt $lines.Count;$i++){if($lines[$i] -ceq 'Network Requests:'){$i}})
    $defaults=@([regex]::Matches($Dump,'(?m)^Active default network: (none|[0-9]+)\r?$'))
    if($starts.Count -ne 1 -or $ends.Count -ne 1 -or $ends[0] -le $starts[0] -or $defaults.Count -ne 1){
        throw 'Restore refused: Android connectivity state is missing or has an unknown format.'
    }
    $ids=[Collections.Generic.HashSet[string]]::new()
    $current=$null
    for($i=$starts[0]+1;$i -lt $ends[0];$i++) {
        $line=$lines[$i]
        if([string]::IsNullOrWhiteSpace($line)){continue}
        if($line.StartsWith('  NetworkAgentInfo{')) {
            if($null -ne $current -and -not $current.Complete){throw 'Restore refused: incomplete Android network record.'}
            $agent=[regex]::Match($line,'^  NetworkAgentInfo\{ ni\{\[type: ([A-Z0-9_]+)\[[^\]\r\n]*\], state: ([A-Z_]+)/([A-Z_]+),.* clat\{[^\r\n]*\} \}$')
            $network=@([regex]::Matches($line,'\snetwork\{([0-9]+)\}\s'))
            $transports=@([regex]::Matches($line,'\snc\{\[ Transports: ([A-Z0-9_|]+) Capabilities: [^\]\r\n]*\]\}'))
            if(-not $agent.Success -or $network.Count -ne 1 -or $transports.Count -ne 1 -or ([regex]::Matches($line,'\{')).Count -ne ([regex]::Matches($line,'\}')).Count){
                throw 'Restore refused: malformed Android network record.'
            }
            if($agent.Groups[1].Value -cne 'VPN' -or $transports[0].Groups[1].Value -cne 'VPN'){
                throw 'Restore refused: a non-VPN network is present. Disconnect it manually before restoring stock updaters.'
            }
            if($agent.Groups[2].Value -cnotin @('CONNECTING','CONNECTED','SUSPENDED','DISCONNECTING','DISCONNECTED') -or $agent.Groups[3].Value -cnotin @('IDLE','SCANNING','CONNECTING','AUTHENTICATING','OBTAINING_IPADDR','CONNECTED','SUSPENDED','DISCONNECTING','DISCONNECTED','FAILED','BLOCKED','VERIFYING_POOR_LINK','CAPTIVE_PORTAL_CHECK')){
                throw 'Restore refused: unknown Android network lifecycle state.'
            }
            if(-not $ids.Add($network[0].Groups[1].Value)){throw 'Restore refused: duplicate Android network identity.'}
            $current=@{Requests=$false;Expected=0;Observed=0;Complete=$false}
            continue
        }
        $requestCounts=[regex]::Match($line,'^    Requests: REQUEST:([0-9]+) LISTEN:([0-9]+) BACKGROUND_REQUEST:([0-9]+) total:([0-9]+)$')
        if($requestCounts.Success -and $null -ne $current -and -not $current.Requests) {
            $count=[int]$requestCounts.Groups[4].Value
            if(([long]$requestCounts.Groups[1].Value+[long]$requestCounts.Groups[2].Value+[long]$requestCounts.Groups[3].Value) -ne $count){throw 'Restore refused: inconsistent Android request counts.'}
            $current.Requests=$true;$current.Expected=$count
            continue
        }
        # NetworkRequest listeners mention WIFI/CELLULAR even with no such network.
        if($line -cmatch '^      NetworkRequest \[ (LISTEN|REQUEST|TRACK_DEFAULT|BACKGROUND_REQUEST) id=[0-9]+, \[.*\] \]$' -and $null -ne $current -and $current.Requests -and -not $current.Complete) {
            $current.Observed++
            continue
        }
        if($line -ceq '    Lingered:' -and $null -ne $current -and $current.Requests -and -not $current.Complete -and $current.Expected -eq $current.Observed) {
            $current.Complete=$true
            continue
        }
        throw 'Restore refused: unrecognized or incomplete Android network state.'
    }
    if($null -ne $current -and -not $current.Complete){throw 'Restore refused: incomplete Android network record.'}
    $active=$defaults[0].Groups[1].Value
    if($active -cne 'none' -and -not $ids.Contains($active)){throw 'Restore refused: active network is absent from the verified VPN-only snapshot.'}
    return [pscustomobject]@{Offline=$true;VpnNetworks=$ids.Count;ActiveDefault=$active}
}
function Get-StockUpdaterRestorePlan($Saved,[string]$ExpectedSerial,[string]$ExpectedFingerprint,[string[]]$ExpectedPackages) {
    if($Saved.Schema -ne 1 -or $Saved.Serial -ne $ExpectedSerial -or $Saved.Fingerprint -ne $ExpectedFingerprint -or @($Saved.Packages).Count -ne 2){throw 'Restore record does not match this device.'}
    $plan=[Collections.Generic.List[object]]::new()
    foreach($package in $ExpectedPackages) {
        $item=@($Saved.Packages | Where-Object Package -CEQ $package)
        if($item.Count -ne 1 -or ($item[0].Enabled -isnot [int] -and $item[0].Enabled -isnot [long]) -or $item[0].Enabled -notin @(0,1,2,3,4)){throw 'Invalid restore state.'}
        $enabled=[int]$item[0].Enabled
        $operation=@{0='default-state';1='enable';2='disable';3='disable-user';4='disable-until-used'}[$enabled]
        $plan.Add([pscustomobject]@{Package=$package;Enabled=$enabled;Operation=$operation})
    }
    # Return only after every item has passed; the caller must never mutate from
    # partially validated records or use an operation supplied by the JSON file.
    return $plan.ToArray()
}
try {
    if((Adb @('-d','get-serialno')) -ne $Serial){throw 'Exactly one matching authorized USB device required.'}
    if((Shell 'getprop ro.build.fingerprint') -ne $fingerprint){throw 'Exact firmware guard failed.'}
    if((Shell 'am get-current-user') -ne '0'){throw 'Expected Android user 0.'}
    if((Shell 'su 0 id') -notmatch 'uid=0\(root\)'){throw 'Factory root check failed.'}
    if((Shell 'pm list packages -e --user 0 net.frameo.frame') -ne 'package:net.frameo.frame'){throw 'Frameo must remain enabled.'}
    $homeBefore=HomeComponent
    $before=@($packages | ForEach-Object {[pscustomobject]@{Package=$_;Enabled=(EnabledState $_)}})
    if($Mode -eq 'Disable') {
        $state=[ordered]@{Schema=1;Serial=$Serial;Fingerprint=$fingerprint;Home=$homeBefore;At=[DateTimeOffset]::UtcNow.ToString('o');Packages=$before}
        $StateFile=Join-Path $directory 'before.json'
        $state | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath $StateFile -Encoding utf8
        foreach($package in $packages){
            $result=Shell "su 0 pm disable-user --user 0 $package"
            if($result -notmatch 'new state: disabled-user'){throw "Package disable did not confirm: $package"}
            [void](Shell "su 0 am force-stop --user 0 $package")
            if((EnabledState $package) -ne 3){throw "Disabled-user state not verified: $package"}
            Write-Output "Disabled for Android user 0: $package"
        }
    } else {
        if(-not $StateFile){throw 'Restore requires the prior before.json file.'}
        $saved=Get-Content -LiteralPath $StateFile -Raw | ConvertFrom-Json
        $restorePlan=@(Get-StockUpdaterRestorePlan $saved $Serial $fingerprint $packages)
        foreach($item in $restorePlan){
            # A snapshot is not an ongoing network interlock. Recheck immediately
            # before each change; never disable Wi-Fi or stop the VPN ourselves.
            [void](Assert-OfflineConnectivity (Shell 'dumpsys connectivity'))
            $package=$item.Package;$operation=$item.Operation
            [void](Shell "su 0 pm $operation --user 0 $package")
            if((EnabledState $package) -ne $item.Enabled){throw "Restore state not verified: $package"}
            Write-Output "Restored recorded enabled state: $package"
        }
    }
    if((HomeComponent) -ne $homeBefore){throw 'HOME changed unexpectedly; keep frame offline and investigate.'}
    if((Shell 'pm list packages -e --user 0 net.frameo.frame') -ne 'package:net.frameo.frame'){throw 'Frameo enabled check failed.'}
    if((Shell 'getprop service.adb.tcp.port') -notin @('','-1') -or (Shell 'getprop persist.adb.tcp.port') -notin @('','-1')){throw 'Unexpected network ADB configuration.'}
    Write-Output "Recorded rollback: $StateFile"
    Write-Output 'HOME, Frameo enabled state and USB access preserved. Frameo self-update gate remains separate.'
} finally {
    $events.ToArray() | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath (Join-Path $directory 'events.json') -Encoding utf8
}
