#requires -Version 7.0
<# Host-only parser/restore-plan checks. Extracts pure functions; never runs ADB or the policy script. #>
$ErrorActionPreference='Stop'
$policy=Join-Path $PSScriptRoot '..\Set-StockUpdaterPolicy.ps1'
$tokens=$null;$parseErrors=$null
$ast=[Management.Automation.Language.Parser]::ParseFile($policy,[ref]$tokens,[ref]$parseErrors)
if($parseErrors.Count){throw 'Policy script has PowerShell syntax errors.'}
foreach($name in @('Assert-OfflineConnectivity','Get-StockUpdaterRestorePlan')) {
    $function=@($ast.FindAll({param($node) $node -is [Management.Automation.Language.FunctionDefinitionAst] -and $node.Name -eq $name},$true))
    if($function.Count -ne 1){throw "Missing pure function: $name"}
    . ([scriptblock]::Create($function[0].Extent.Text))
}
$script:checks=0
function Check([bool]$Condition,[string]$Description){$script:checks++;if(-not $Condition){throw $Description}}
function Refuses([scriptblock]$Action,[string]$Description){
    $refused=$false
    try{[void](& $Action)}catch{$refused=$true}
    Check $refused $Description
}
$empty=@'
NetworkFactories for: WIFI Ethernet

Active default network: none

Current Networks:

Network Requests:
  uid/pid:1000/100 NetworkRequest [ LISTEN id=1, [ Transports: WIFI Capabilities: INTERNET&NOT_VPN] ]
'@
$vpn=@'
NetworkFactories for: WIFI Ethernet

Active default network: none

Current Networks:
  NetworkAgentInfo{ ni{[type: VPN[], state: CONNECTED/CONNECTED, reason: agentConnect, extra: (none), failover: false, available: true, roaming: false]}  network{101}  nethandle{433808132830}  lp{{InterfaceName: tun1 LinkAddresses: [10.1.0.1/24,] Routes: [] DnsAddresses: [] Domains: MTU: 0}}  nc{[ Transports: VPN Capabilities: INTERNET&NOT_RESTRICTED&TRUSTED&VALIDATED&FOREGROUND]}  Score{0}  everValidated{true} lastValidated{true} created{true} lingering{false} explicitlySelected{false} acceptUnvalidated{false} everCaptivePortalDetected{false} lastCaptivePortalDetected{false} clat{null} }
    Requests: REQUEST:0 LISTEN:1 BACKGROUND_REQUEST:0 total:1
      NetworkRequest [ LISTEN id=9, [ Transports: CELLULAR|WIFI|ETHERNET|VPN Capabilities: INTERNET&NOT_RESTRICTED&TRUSTED] ]
    Lingered:

Network Requests:
  uid/pid:1000/100 NetworkRequest [ LISTEN id=1, [ Transports: WIFI Capabilities: INTERNET&NOT_VPN] ]
'@
Check ((Assert-OfflineConnectivity $empty).VpnNetworks -eq 0) 'A complete no-network snapshot must pass.'
Check ((Assert-OfflineConnectivity $vpn).VpnNetworks -eq 1) 'VPN-only state must pass, despite WIFI listener text.'
Check ((Assert-OfflineConnectivity ($vpn.Replace('Active default network: none','Active default network: 101'))).Offline) 'A VPN default without an underlying network must pass.'
Check ((Assert-OfflineConnectivity ($vpn.Replace("`n","`r`n"))).Offline) 'Windows line endings must pass.'
foreach($type in @('WIFI','ETHERNET','MOBILE','BLUETOOTH','UNKNOWN')) {
    $network=$vpn.Replace('type: VPN[]',"type: $type[]").Replace('Transports: VPN Capabilities:',"Transports: $type Capabilities:")
    Refuses {Assert-OfflineConnectivity $network} "Non-VPN $type must fail even with no active default."
}
$wifi=$vpn.Replace('type: VPN[]','type: WIFI[]').Replace('Transports: VPN Capabilities:','Transports: WIFI Capabilities:').Replace('&VALIDATED','').Replace('Validated{true}','Validated{false}')
Refuses {Assert-OfflineConnectivity $wifi} 'Unvalidated Wi-Fi still blocks Restore.'
Refuses {Assert-OfflineConnectivity ($wifi.Replace('CONNECTED/CONNECTED','DISCONNECTED/DISCONNECTED'))} 'Any listed non-VPN network is refused conservatively.'
Refuses {Assert-OfflineConnectivity ($vpn.Replace('Transports: VPN Capabilities:','Transports: VPN|WIFI Capabilities:'))} 'Mixed transport state is not verified VPN-only.'
Refuses {Assert-OfflineConnectivity ($vpn.Replace('Active default network: none','Active default network: 102'))} 'An unknown active network must fail.'
Refuses {Assert-OfflineConnectivity ''} 'Empty state must fail.'
Refuses {Assert-OfflineConnectivity 'Active default network: none'} 'No-default alone is insufficient.'
Refuses {Assert-OfflineConnectivity ($empty.Replace('Current Networks:','Unknown networks:'))} 'Missing start delimiter must fail.'
Refuses {Assert-OfflineConnectivity ($empty.Replace('Network Requests:','Unknown requests:'))} 'Missing end delimiter must fail.'
Refuses {Assert-OfflineConnectivity ($empty + "`nCurrent Networks:")} 'Duplicate section delimiters must fail.'
Refuses {Assert-OfflineConnectivity ($vpn.Replace('clat{null} }','clat{null}'))} 'Truncated agent rows must fail.'
Refuses {Assert-OfflineConnectivity ($vpn.Replace('total:1','total:2'))} 'Inconsistent request totals must fail.'
Refuses {Assert-OfflineConnectivity ($vpn.Replace('    Lingered:','    Unexpected:'))} 'Unknown network subsection must fail.'
Refuses {Assert-OfflineConnectivity ($empty.Replace("Current Networks:","Current Networks:`n  unknown active connection"))} 'Unexpected network content must fail.'
Refuses {Assert-OfflineConnectivity ($vpn.Replace('CONNECTED/CONNECTED','UNKNOWN/UNKNOWN'))} 'Unknown VPN lifecycle state must fail.'
$vpnBody=($vpn -split "Current Networks:`n",2)[1] -split "`nNetwork Requests:",2 | Select-Object -First 1
$wifiBody=$vpnBody.Replace('network{101}','network{102}').Replace('type: VPN[]','type: WIFI[]').Replace('Transports: VPN Capabilities:','Transports: WIFI Capabilities:')
Refuses {Assert-OfflineConnectivity ($vpn.Replace("`nNetwork Requests:","`n$wifiBody`nNetwork Requests:"))} 'A VPN must not hide a second Wi-Fi network.'
Refuses {Assert-OfflineConnectivity ($vpn.Replace("`nNetwork Requests:","`n$vpnBody`nNetwork Requests:"))} 'Duplicate network identities must fail.'
Refuses {Assert-OfflineConnectivity ($vpn.Replace('      NetworkRequest [ LISTEN id=9','      NetworkRequest [ UNKNOWN id=9'))} 'Unknown request syntax must fail.'

$expected=@('com.adups.fota','android.rockchip.update.service')
function SavedRecord {return [pscustomobject]@{Schema=1;Serial='test-device';Fingerprint='test-firmware';Packages=@([pscustomobject]@{Package=$expected[0];Enabled=0},[pscustomobject]@{Package=$expected[1];Enabled=1})}}
$plan=@(Get-StockUpdaterRestorePlan (SavedRecord) 'test-device' 'test-firmware' $expected)
Check ($plan.Count -eq 2 -and $plan[0].Operation -ceq 'default-state' -and $plan[1].Operation -ceq 'enable') 'Both exact saved states must produce fixed operations.'
foreach($bad in @(-1,5,'0',0.5,$null)) {
    $saved=SavedRecord;$saved.Packages[1].Enabled=$bad
    Refuses {Get-StockUpdaterRestorePlan $saved 'test-device' 'test-firmware' $expected} 'Invalid second state must reject the whole restore plan.'
}
$saved=SavedRecord;$saved.Packages[1].Package=$expected[0]
Refuses {Get-StockUpdaterRestorePlan $saved 'test-device' 'test-firmware' $expected} 'Duplicate package records must fail.'
$saved=SavedRecord;$saved.Packages[1].Package='other.package'
Refuses {Get-StockUpdaterRestorePlan $saved 'test-device' 'test-firmware' $expected} 'Another package cannot enter the restore plan.'
$saved=SavedRecord;$saved.Packages[1].Enabled=99
$emitted=[Collections.Generic.List[object]]::new()
try{Get-StockUpdaterRestorePlan $saved 'test-device' 'test-firmware' $expected | ForEach-Object {$emitted.Add($_)}}catch{}
Check ($emitted.Count -eq 0) 'A bad second item must not emit the first restore operation.'
Refuses {Get-StockUpdaterRestorePlan (SavedRecord) 'other-device' 'test-firmware' $expected} 'Wrong device record must fail.'
Refuses {Get-StockUpdaterRestorePlan (SavedRecord) 'test-device' 'other-firmware' $expected} 'Wrong firmware record must fail.'

$sample=Join-Path $PSScriptRoot '..\..\local\firewall\probe\runs\20261206T100345-inventory\connectivity.txt'
if(Test-Path -LiteralPath $sample) {
    Check ((Assert-OfflineConnectivity (Get-Content -LiteralPath $sample -Raw)).VpnNetworks -eq 1) 'The inspected Android 8.1 VPN-only sample must pass.'
}
Write-Output "Host-only restore guards passed: $script:checks checks. No device commands were executed."
