#requires -Version 7.0
<#
Read-only logical firmware capture for the measured SSA_Frame_20251217 frame.
Requires an already running, authorized USB ADB server on PC loopback port 5037.
No commands write to the frame. Userdata, physical NAND/OOB and restoration are excluded.
Backups are private and must remain outside the source repository.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)][ValidatePattern('^[A-Za-z0-9._-]+$')][string]$Serial,
    [string]$BackupRoot = 'C:\Frame-Backups',
    [string]$AdbPath = 'C:\DevTools\android-sdk\platform-tools\adb.exe',
    [switch]$ProbeOnly,
    [ValidateRange(10,120)][int]$ChunkTimeoutSeconds = 60,
    [ValidateRange(60,900)][int]$HashTimeoutSeconds = 300
)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$expectedFingerprint = 'rockchip/rk3326_go/rk3326_go:8.1.0/OC/025023:user/release-keys'
$expectedBuild = 'SSA_Frame_20251217'
$expectedTotalBytes = [long]3414687744
$repositoryPath = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..')).TrimEnd('\','/')
$backupPath = [IO.Path]::GetFullPath($BackupRoot).TrimEnd('\','/')
if ($backupPath -eq $repositoryPath -or $backupPath.StartsWith($repositoryPath + [IO.Path]::DirectorySeparatorChar,[StringComparison]::OrdinalIgnoreCase)) {
    throw 'BackupRoot must be outside the source repository.'
}
if (-not (Test-Path -LiteralPath $backupPath -PathType Container)) { throw 'Create the approved BackupRoot directory before running this script.' }
if (-not (Test-Path -LiteralPath $AdbPath -PathType Leaf)) { throw "ADB executable missing: $AdbPath" }

# All source regions are fixed, reviewed block-device paths; no caller-provided remote commands.
$partitionRows = @(
    @('uboot',1,16384,8192), @('trust',2,24576,8192), @('misc',3,32768,8192),
    @('resource',4,40960,32768), @('kernel',5,73728,65536), @('boot',6,139264,65536),
    @('recovery',7,204800,262144), @('backup',8,466944,393216), @('security',9,860160,8192),
    @('cache',10,868352,786432), @('system',11,1654784,3932160), @('metadata',12,5586944,32768),
    @('vendor',13,5619712,786432), @('oem',14,6406144,262144), @('frp',15,6668288,1024),
    @('userdata',16,6669312,53885919)
)
$regions = @([pscustomobject]@{Name='disk-header'; Node='/dev/block/rknand0'; Bytes=[long](8MB); Bounded=$true})
foreach ($row in $partitionRows | Where-Object { $_[1] -le 15 }) {
    $regions += [pscustomobject]@{Name=[string]$row[0]; Node="/dev/block/rknand0p$($row[1])"; Bytes=([long]$row[3] * 512); Bounded=$false}
}
if (($regions | Measure-Object -Property Bytes -Sum).Sum -ne $expectedTotalBytes) { throw 'Internal region schema mismatch.' }

function Invoke-AdbRead {
    param([string[]]$AdbArguments, [int]$TimeoutSeconds = 30, [string]$BinaryPath, [string]$Label = 'ADB read')
    $arguments = @('-H','127.0.0.1','-P','5037') + $AdbArguments
    $start = [Diagnostics.ProcessStartInfo]::new()
    $start.FileName = $AdbPath
    $start.UseShellExecute = $false
    $start.CreateNoWindow = $true
    $start.RedirectStandardOutput = $true
    $start.RedirectStandardError = $true
    foreach ($argument in $arguments) { $start.ArgumentList.Add($argument) }
    $process = [Diagnostics.Process]::new()
    $process.StartInfo = $start
    $file = $null
    $watch = [Diagnostics.Stopwatch]::StartNew()
    try {
        if ($BinaryPath) { $file = [IO.FileStream]::new($BinaryPath,[IO.FileMode]::CreateNew,[IO.FileAccess]::Write,[IO.FileShare]::None,1048576) }
        [void]$process.Start()
        $stderrTask = $process.StandardError.ReadToEndAsync()
        if ($file) { $stdoutTask = $process.StandardOutput.BaseStream.CopyToAsync($file) }
        else { $stdoutTask = $process.StandardOutput.ReadToEndAsync() }
        $nextHeartbeat = 15
        while (-not $process.WaitForExit(1000)) {
            if ($watch.Elapsed.TotalSeconds -ge $TimeoutSeconds) {
                $process.Kill($true)
                [void]$process.WaitForExit(5000)
                throw "$Label timed out after $TimeoutSeconds seconds; capture is not verified."
            }
            if ($watch.Elapsed.TotalSeconds -ge $nextHeartbeat) {
                Write-Host ("{0}: still reading ({1:N0}s)" -f $Label,$watch.Elapsed.TotalSeconds)
                $nextHeartbeat += 15
            }
        }
        if (-not $stdoutTask.Wait(5000) -or -not $stderrTask.Wait(5000)) { throw "${Label}: output pipe did not finish." }
        $stderr = $stderrTask.GetAwaiter().GetResult()
        if ($process.ExitCode -ne 0) { throw "$Label failed (exit $($process.ExitCode)): $stderr" }
        if ($file) {
            [void]$stdoutTask.GetAwaiter().GetResult()
            $file.Flush($true)
            return [pscustomobject]@{Bytes=$file.Length; Seconds=$watch.Elapsed.TotalSeconds; Stderr=$stderr}
        }
        return [string]$stdoutTask.GetAwaiter().GetResult()
    } finally {
        if ($null -ne $file) { $file.Dispose() }
        $process.Dispose()
        $watch.Stop()
    }
}

function Read-ShellText {
    param([string]$Command, [int]$TimeoutSeconds = 30, [string]$Label = 'Device read')
    return (Invoke-AdbRead -AdbArguments @('-s',$Serial,'shell',$Command) -TimeoutSeconds $TimeoutSeconds -Label $Label).Trim()
}

function Confirm-Target {
    $usbSerial = (Invoke-AdbRead -AdbArguments @('-d','get-serialno') -Label 'USB identity').Trim()
    $state = (Invoke-AdbRead -AdbArguments @('-d','get-state') -Label 'USB authorization').Trim()
    if ($usbSerial -ne $Serial -or $state -ne 'device') { throw 'Expected one authorized USB device matching the requested serial.' }
    if ((Read-ShellText 'getprop ro.build.fingerprint') -ne $expectedFingerprint) { throw 'Firmware fingerprint does not match the measured device.' }
    if ((Read-ShellText 'getprop ro.build.display.id') -ne $expectedBuild) { throw 'Firmware build ID mismatch.' }
    if ((Read-ShellText 'getprop ro.board.platform') -ne 'rk3326') { throw 'Platform mismatch.' }
    if ((Read-ShellText 'su 0 id') -notmatch '\buid=0\(root\)') { throw 'Factory root identity check failed.' }
}

function Get-SourceHash {
    param([string]$Node,[long]$Bytes,[bool]$Bounded)
    if ($Bounded) {
        $blocks = [long]($Bytes / 4096)
        # Hash before su can transform its output: pipeline is INSIDE the privileged shell.
        $command = "su 0 sh -c 'dd if=$Node bs=4096 count=$blocks 2>/dev/null | sha256sum'"
    } else { $command = "su 0 sha256sum $Node" }
    $value = Read-ShellText -Command $command -TimeoutSeconds $HashTimeoutSeconds -Label "Hash $Node"
    if ($value -notmatch '^([0-9a-fA-F]{64})\s+\S+\s*$') { throw "Unexpected source SHA-256 output for $Node." }
    return $Matches[1].ToLowerInvariant()
}

# Efficient local verification; operates on host backup files only.
if (-not ('FrameBackupReadbackV1' -as [type])) {
    Add-Type -TypeDefinition @'
using System;
using System.IO;
using System.Security.Cryptography;
public static class FrameBackupReadbackV1 {
    public static string[] Inspect(string path) {
        long offset=0, firstCc=-1;
        byte[] block=new byte[4096];
        using (var input=new FileStream(path,FileMode.Open,FileAccess.Read,FileShare.Read,1048576))
        using (var hash=IncrementalHash.CreateHash(HashAlgorithmName.SHA256)) {
            while (true) {
                int length=0, read;
                while (length<block.Length && (read=input.Read(block,length,block.Length-length))>0) length+=read;
                if (length==0) break;
                hash.AppendData(block,0,length);
                if (length==4096 && firstCc<0) {
                    bool all=true;
                    for (int i=0;i<length;i++) if (block[i]!=0xCC) { all=false; break; }
                    if (all) firstCc=offset;
                }
                offset+=length;
            }
            return new string[] {BitConverter.ToString(hash.GetHashAndReset()).Replace("-", "").ToLowerInvariant(),firstCc.ToString(),offset.ToString()};
        }
    }
}
'@
}

Confirm-Target
if ((Read-ShellText 'cat /sys/class/block/rknand0/size') -ne '60555264') { throw 'Logical disk size mismatch.' }
if ((Read-ShellText 'cat /sys/class/block/rknand0/queue/logical_block_size') -ne '512') { throw 'Logical block size mismatch.' }
foreach ($row in $partitionRows) {
    $node = "rknand0p$($row[1])"
    $actual = Read-ShellText "cat /sys/class/block/$node/start /sys/class/block/$node/size"
    $numbers = @($actual -split '\s+')
    if ($numbers.Count -ne 2 -or $numbers[0] -ne [string]$row[2] -or $numbers[1] -ne [string]$row[3]) { throw "Partition schema mismatch: $node" }
    if ((Read-ShellText "readlink -f /dev/block/by-name/$($row[0])") -ne "/dev/block/$node") { throw "Partition name mapping mismatch: $($row[0])" }
}

$requiredBytes = if ($ProbeOnly) { [long](1MB) } else { $expectedTotalBytes + 256MB }
$drive = [IO.DriveInfo]::new([IO.Path]::GetPathRoot($backupPath))
if ($drive.AvailableFreeSpace -lt $requiredBytes) { throw 'Insufficient host free space for the selected capture.' }
$runPath = Join-Path $backupPath ('SSA_Frame_20251217-' + [DateTimeOffset]::UtcNow.ToString('yyyyMMddTHHmmssZ') + '-' + [Guid]::NewGuid().ToString('N').Substring(0,8))
[void](New-Item -ItemType Directory -Path $runPath)
$manifest = [ordered]@{
    SchemaVersion=1; StartedUtc=[DateTimeOffset]::UtcNow.ToString('o'); FinishedUtc=$null
    Status='running'; Serial=$Serial; Fingerprint=$expectedFingerprint; Build=$expectedBuild
    ProbeOnly=[bool]$ProbeOnly; ExpectedFirmwareBytes=$expectedTotalBytes; CapturedFirmwareBytes=[long]0
    Method='USB ADB exec-out; factory su; input-only dd; 8 MiB chunks; independent pre/post device hashes'
    Scope='Logical disk header and partitions p1-p15; no userdata, physical NAND/OOB or tested restoration'
    AdbVersion=(Invoke-AdbRead -AdbArguments @('version')).Trim(); Regions=[Collections.Generic.List[object]]::new(); Error=$null
}
function Save-Manifest { $manifest | ConvertTo-Json -Depth 10 | Set-Content -LiteralPath (Join-Path $runPath 'manifest.json') -Encoding utf8 }
Save-Manifest

function Capture-Region {
    param([string]$Name,[string]$Node,[long]$Bytes,[bool]$Bounded,[bool]$IsProbe=$false)
    $record = [ordered]@{
        Name=$Name; Source=$Node; ExpectedBytes=$Bytes; CapturedBytes=[long]0; Status='reading'; File="$Name.img.partial"
        StartedUtc=[DateTimeOffset]::UtcNow.ToString('o'); FinishedUtc=$null
        DeviceSha256Before=$null; DeviceSha256After=$null; HostSha256=$null; FirstAlignedCcBlock=$null
        Chunks=[Collections.Generic.List[object]]::new(); Error=$null
    }
    $manifest.Regions.Add($record)
    Save-Manifest
    $partialPath = Join-Path $runPath $record.File
    try {
        Confirm-Target
        $record.DeviceSha256Before = Get-SourceHash -Node $Node -Bytes $Bytes -Bounded $Bounded
        Save-Manifest
        $destination = [IO.FileStream]::new($partialPath,[IO.FileMode]::CreateNew,[IO.FileAccess]::Write,[IO.FileShare]::None,1048576)
        try {
            for ([long]$offset=0; $offset -lt $Bytes; $offset += 8MB) {
                $chunkBytes = [long][Math]::Min([long](8MB),$Bytes-$offset)
                if (($offset % 4096) -ne 0 -or ($chunkBytes % 4096) -ne 0) { throw 'Unaligned internal chunk schema.' }
                $skip = [long]($offset / 4096)
                $count = [long]($chunkBytes / 4096)
                $chunkPath = Join-Path $runPath ("$Name-chunk-$skip.partial")
                $command = "su 0 dd if=$Node bs=4096 skip=$skip count=$count 2>/dev/null"
                $chunk = Invoke-AdbRead -AdbArguments @('-s',$Serial,'exec-out',$command) -TimeoutSeconds $ChunkTimeoutSeconds -BinaryPath $chunkPath -Label "$Name offset $offset"
                if ($chunk.Bytes -ne $chunkBytes) { throw "$Name chunk length mismatch: expected $chunkBytes, received $($chunk.Bytes)." }
                $source = [IO.File]::OpenRead($chunkPath)
                try { $source.CopyTo($destination) } finally { $source.Dispose() }
                $record.CapturedBytes += $chunk.Bytes
                $record.Chunks.Add([ordered]@{Offset=$offset; Bytes=$chunk.Bytes; Seconds=$chunk.Seconds; Stderr=$chunk.Stderr})
                Save-Manifest
                # Delete only the exact transient file whose bytes were copied to the retained partial image.
                [IO.File]::Delete($chunkPath)
                Write-Host ("{0}: {1:N2}/{2:N2} MiB captured" -f $Name,($record.CapturedBytes/1MB),($Bytes/1MB))
            }
            $destination.Flush($true)
        } finally { $destination.Dispose() }
        if ((Get-Item -LiteralPath $partialPath).Length -ne $Bytes) { throw "$Name final file length mismatch." }
        $inspection = [FrameBackupReadbackV1]::Inspect($partialPath)
        $record.HostSha256 = $inspection[0]
        $record.FirstAlignedCcBlock = [long]$inspection[1]
        if ([long]$inspection[2] -ne $Bytes) { throw "$Name readback length mismatch." }
        if ($record.FirstAlignedCcBlock -ge 0) { throw "$Name contains an aligned 4 KiB all-0xCC block; capture requires investigation." }
        $record.DeviceSha256After = Get-SourceHash -Node $Node -Bytes $Bytes -Bounded $Bounded
        if ($record.HostSha256 -ne $record.DeviceSha256Before -or $record.HostSha256 -ne $record.DeviceSha256After) {
            throw "$Name hashes disagree. Source may have changed or transport may be corrupt; not verified."
        }
        $finalPath = Join-Path $runPath "$Name.img"
        [IO.File]::Move($partialPath,$finalPath)
        $record.File = "$Name.img"
        $record.Status = 'verified'
        $record.FinishedUtc = [DateTimeOffset]::UtcNow.ToString('o')
        if (-not $IsProbe) { $manifest.CapturedFirmwareBytes += $Bytes }
        Save-Manifest
        Write-Host "$Name verified: $($record.HostSha256)"
    } catch {
        $record.Status = 'failed'
        $record.Error = $_.Exception.Message
        $record.FinishedUtc = [DateTimeOffset]::UtcNow.ToString('o')
        Save-Manifest
        throw
    }
}

try {
    Capture-Region -Name 'transport-probe' -Node '/dev/block/rknand0p6' -Bytes 4096 -Bounded $true -IsProbe $true
    if (-not $ProbeOnly) {
        foreach ($region in $regions) { Capture-Region -Name $region.Name -Node $region.Node -Bytes $region.Bytes -Bounded $region.Bounded }
        if ($manifest.CapturedFirmwareBytes -ne $expectedTotalBytes) { throw 'Total captured firmware bytes mismatch.' }
    }
    $manifest.Status = if ($ProbeOnly) { 'probe-verified' } else { 'logical-firmware-verified' }
} catch {
    $manifest.Status = 'failed'
    $manifest.Error = $_.Exception.Message
    throw
} finally {
    $manifest.FinishedUtc = [DateTimeOffset]::UtcNow.ToString('o')
    Save-Manifest
    Write-Host "Private capture directory: $runPath"
    Write-Host 'This capture does not establish a tested restoration procedure or a consistent userdata snapshot.'
}
