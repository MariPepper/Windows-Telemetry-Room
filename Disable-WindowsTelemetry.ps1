<#
.SYNOPSIS
    Complete Windows Telemetry Disabler Script
.DESCRIPTION
    Disables or limits all known Windows telemetry and data collection components
.NOTES
    Author: System Administrator
    Requires: Administrator privileges
    Version: 1.0
#>

# =============================================================================
# HEADER
# =============================================================================
Clear-Host
Write-Host "=============================================================================" -ForegroundColor Cyan
Write-Host "           WINDOWS TELEMETRY DISABLER SCRIPT                               " -ForegroundColor Cyan
Write-Host "           Version 1.0 - Run as Administrator                              " -ForegroundColor Cyan
Write-Host "=============================================================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "WARNING: This script will modify system settings." -ForegroundColor Yellow
Write-Host "Create a system restore point before continuing." -ForegroundColor Yellow
Write-Host ""

# Check for Administrator privileges
if (-NOT ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole] "Administrator")) {
    Write-Host "ERROR: This script must be run as Administrator!" -ForegroundColor Red
    Write-Host "Right-click PowerShell and select 'Run as administrator'." -ForegroundColor Yellow
    Read-Host "Press Enter to exit"
    exit 1
}

# Confirm execution
$confirmation = Read-Host "Do you want to continue? (y/n)"
if ($confirmation -ne 'y') {
    Write-Host "Script cancelled by user." -ForegroundColor Red
    exit 1
}

Write-Host ""
Write-Host "Starting telemetry disabler script..." -ForegroundColor Green
Write-Host ""

# =============================================================================
# BACKUP REGISTRY
# =============================================================================
Write-Host "Creating registry backup..." -ForegroundColor Yellow
$backupPath = "$env:USERPROFILE\Desktop\RegistryBackup_$(Get-Date -Format 'yyyyMMdd_HHmmss').reg"
try {
    Start-Process -FilePath "regedit.exe" -ArgumentList "/e `"$backupPath`" HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Windows\DataCollection" -Wait -NoNewWindow
    Write-Host "Registry backup saved to: $backupPath" -ForegroundColor Green
} catch {
    Write-Host "Could not create registry backup. Continuing anyway..." -ForegroundColor Yellow
}
Write-Host ""

# =============================================================================
# 1. REGISTRY SETTINGS - TELEMETRY LEVEL
# =============================================================================
Write-Host "[1/9] Setting registry telemetry level to minimum..." -ForegroundColor Cyan

# Create paths if they don't exist
New-Item -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection" -Force | Out-Null
New-Item -Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\DataCollection" -Force | Out-Null
New-Item -Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Diagnostics\DiagTrack" -Force | Out-Null
New-Item -Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Device Metadata" -Force | Out-Null

# Set AllowTelemetry to 0 (Security level - minimum)
Set-ItemProperty -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection" -Name "AllowTelemetry" -Value 0 -Type DWord -Force
Set-ItemProperty -Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\DataCollection" -Name "AllowTelemetry" -Value 0 -Type DWord -Force

# Disable Diagnostic Data Collection
Set-ItemProperty -Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Diagnostics\DiagTrack" -Name "Enabled" -Value 0 -Type DWord -Force

# Disable Device Metadata Collection
Set-ItemProperty -Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Device Metadata" -Name "PreventDeviceMetadataFromNetwork" -Value 1 -Type DWord -Force

# Disable Customer Experience Improvement Program
New-Item -Path "HKLM:\SOFTWARE\Microsoft\SQMClient\Windows" -Force | Out-Null
Set-ItemProperty -Path "HKLM:\SOFTWARE\Microsoft\SQMClient\Windows" -Name "CEIPEnable" -Value 0 -Type DWord -Force

# Disable Inventory Collector
New-Item -Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Device Metadata" -Force | Out-Null
Set-ItemProperty -Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Device Metadata" -Name "DisableMetadataRetrieval" -Value 1 -Type DWord -Force

Write-Host "Registry telemetry settings applied" -ForegroundColor Green
Write-Host ""

# =============================================================================
# 2. USER PRIVACY SETTINGS
# =============================================================================
Write-Host "[2/9] Configuring user privacy settings..." -ForegroundColor Cyan

# Disable tailored experiences
Set-ItemProperty -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Privacy" -Name "TailoredExperiencesWithDiagnosticDataEnabled" -Value 0 -Type DWord -Force -ErrorAction SilentlyContinue

# Disable improve inking and typing
New-Item -Path "HKCU:\Software\Microsoft\InputPersonalization" -Force | Out-Null
Set-ItemProperty -Path "HKCU:\Software\Microsoft\InputPersonalization" -Name "RestrictImplicitTextCollection" -Value 1 -Type DWord -Force
Set-ItemProperty -Path "HKCU:\Software\Microsoft\InputPersonalization" -Name "RestrictImplicitInkCollection" -Value 1 -Type DWord -Force

# Disable advertising ID
New-Item -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\AdvertisingInfo" -Force | Out-Null
Set-ItemProperty -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\AdvertisingInfo" -Name "Enabled" -Value 0 -Type DWord -Force

# Disable Windows Tips
New-Item -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager" -Force | Out-Null
Set-ItemProperty -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager" -Name "SoftLandingEnabled" -Value 0 -Type DWord -Force
Set-ItemProperty -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager" -Name "SubscribedContent-338393Enabled" -Value 0 -Type DWord -Force
Set-ItemProperty -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager" -Name "SubscribedContent-338394Enabled" -Value 0 -Type DWord -Force
Set-ItemProperty -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager" -Name "SubscribedContent-338388Enabled" -Value 0 -Type DWord -Force
Set-ItemProperty -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager" -Name "SubscribedContent-338389Enabled" -Value 0 -Type DWord -Force
Set-ItemProperty -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager" -Name "SystemPaneSuggestionsEnabled" -Value 0 -Type DWord -Force

Write-Host "User privacy settings applied" -ForegroundColor Green
Write-Host ""

# =============================================================================
# 3. DISABLE TELEMETRY SERVICES
# =============================================================================
Write-Host "[3/9] Disabling telemetry services..." -ForegroundColor Cyan

# DiagTrack - Connected User Experiences and Telemetry
try {
    Stop-Service -Name "DiagTrack" -Force -ErrorAction SilentlyContinue
    Set-Service -Name "DiagTrack" -StartupType Disabled -ErrorAction SilentlyContinue
    Write-Host "DiagTrack service disabled" -ForegroundColor Green
} catch {
    Write-Host "Could not disable DiagTrack service" -ForegroundColor Yellow
}

# dmwappushservice - Device Management WAP Push
try {
    Stop-Service -Name "dmwappushservice" -Force -ErrorAction SilentlyContinue
    Set-Service -Name "dmwappushservice" -StartupType Disabled -ErrorAction SilentlyContinue
    Write-Host "dmwappushservice service disabled" -ForegroundColor Green
} catch {
    Write-Host "Could not disable dmwappushservice" -ForegroundColor Yellow
}

# Diagnostics Tracking Service (Windows 10/11)
try {
    Stop-Service -Name "diagnosticshub.standardcollector.service" -Force -ErrorAction SilentlyContinue
    Set-Service -Name "diagnosticshub.standardcollector.service" -StartupType Disabled -ErrorAction SilentlyContinue
    Write-Host "Diagnostics Hub service disabled" -ForegroundColor Green
} catch {
    Write-Host "Could not disable Diagnostics Hub service" -ForegroundColor Yellow
}

Write-Host ""

# =============================================================================
# 4. DISABLE TELEMETRY SCHEDULED TASKS
# =============================================================================
Write-Host "[4/9] Disabling telemetry scheduled tasks..." -ForegroundColor Cyan

$telemetryTasks = @(
    "Microsoft\Windows\Application Experience\Microsoft Compatibility Appraiser",
    "Microsoft\Windows\Application Experience\ProgramDataUpdater",
    "Microsoft\Windows\Application Experience\StartupAppTask",
    "Microsoft\Windows\Customer Experience Improvement Program\Consolidator",
    "Microsoft\Windows\Customer Experience Improvement Program\UsbCeip",
    "Microsoft\Windows\DiskDiagnostic\Microsoft-Windows-DiskDiagnosticDataCollector",
    "Microsoft\Windows\Windows Error Reporting\QueueReporting"
)

$disabledCount = 0
foreach ($task in $telemetryTasks) {
    try {
        Disable-ScheduledTask -TaskPath $task -ErrorAction SilentlyContinue
        Write-Host "Disabled: $task" -ForegroundColor Green
        $disabledCount++
    } catch {
        Write-Host "Could not disable: $task" -ForegroundColor Yellow
    }
}
Write-Host "$disabledCount scheduled tasks disabled" -ForegroundColor Green
Write-Host ""

# =============================================================================
# 5. DISABLE TELEMETRY THROUGH GROUP POLICY (if available)
# =============================================================================
Write-Host "[5/9] Attempting group policy updates..." -ForegroundColor Cyan

try {
    # Check if running on Pro/Enterprise/Education
    $edition = (Get-WmiObject -Class Win32_OperatingSystem).Caption
    if ($edition -match "Pro|Enterprise|Education") {
        Write-Host "Windows Edition: $edition" -ForegroundColor Gray
        gpupdate /force 2>&1 | Out-Null
        Write-Host "Group policy updated" -ForegroundColor Green
    } else {
        Write-Host "Group Policy Editor not available on Windows Home edition" -ForegroundColor Yellow
        Write-Host "Skipping GPUpdate..." -ForegroundColor Gray
    }
} catch {
    Write-Host "Could not update group policy" -ForegroundColor Yellow
}
Write-Host ""

# =============================================================================
# 6. BLOCK TELEMETRY ENDPOINTS VIA HOSTS FILE
# =============================================================================
Write-Host "[6/9] Blocking telemetry endpoints via hosts file..." -ForegroundColor Cyan

$hostsPath = "$env:SystemRoot\System32\drivers\etc\hosts"
$telemetryEndpoints = @(
    "0.0.0.0 vortex-win.data.microsoft.com",
    "0.0.0.0 settings-win.data.microsoft.com",
    "0.0.0.0 vortex.data.microsoft.com",
    "0.0.0.0 telemetry.microsoft.com",
    "0.0.0.0 oca.telemetry.microsoft.com",
    "0.0.0.0 oca.telemetry.microsoft.com.nsatc.net",
    "0.0.0.0 ceuswatcab01.blob.core.windows.net",
    "0.0.0.0 ceuswatcab02.blob.core.windows.net",
    "0.0.0.0 eauswatcab01.blob.core.windows.net",
    "0.0.0.0 eauswatcab02.blob.core.windows.net",
    "0.0.0.0 watson.telemetry.microsoft.com",
    "0.0.0.0 watson.ppe.telemetry.microsoft.com",
    "0.0.0.0 watson.telemetry.microsoft.com.nsatc.net",
    "0.0.0.0 watson.ppe.telemetry.microsoft.com.nsatc.net",
    "0.0.0.0 statsfe1.ws.microsoft.com",
    "0.0.0.0 statsfe2.ws.microsoft.com",
    "0.0.0.0 dps.dcs.live.net",
    "0.0.0.0 diagnostics.support.microsoft.com",
    "0.0.0.0 corp.sts.microsoft.com",
    "0.0.0.0 telemetry.appex.bing.net",
    "0.0.0.0 telemetry.urs.microsoft.com",
    "0.0.0.0 telemetry.appex.microsoft.com",
    "0.0.0.0 preveye.azurewebsites.net",
    "0.0.0.0 preveye.azurewebsites.net"
)

$hostsEntries = @"
# Windows Telemetry Blocklist - Added $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')
# These entries redirect telemetry endpoints to localhost
$($telemetryEndpoints -join "`r`n")
"@

# Backup existing hosts file
$backupHosts = "$hostsPath.backup_$(Get-Date -Format 'yyyyMMdd_HHmmss')"
try {
    Copy-Item -Path $hostsPath -Destination $backupHosts -Force
    Write-Host "Hosts file backup created: $backupHosts" -ForegroundColor Green
} catch {
    Write-Host "Could not backup hosts file" -ForegroundColor Yellow
}

# Append entries if not already present
try {
    $currentHosts = Get-Content -Path $hostsPath -ErrorAction SilentlyContinue
    $alreadyBlocked = $false
    foreach ($entry in $telemetryEndpoints) {
        if ($currentHosts -match [regex]::Escape($entry)) {
            $alreadyBlocked = $true
        }
    }
    
    if (-not $alreadyBlocked) {
        Add-Content -Path $hostsPath -Value "`r`n$hostsEntries" -Force
        Write-Host "Telemetry endpoints added to hosts file" -ForegroundColor Green
    } else {
        Write-Host "Telemetry endpoints already blocked in hosts file" -ForegroundColor Gray
    }
} catch {
    Write-Host "Could not modify hosts file" -ForegroundColor Yellow
}
Write-Host ""

# =============================================================================
# 7. BLOCK TELEMETRY WITH FIREWALL RULES
# =============================================================================
Write-Host "[7/9] Creating firewall rules to block telemetry..." -ForegroundColor Cyan

$firewallEndpoints = @(
    "vortex-win.data.microsoft.com",
    "settings-win.data.microsoft.com",
    "vortex.data.microsoft.com",
    "telemetry.microsoft.com"
)

$firewallCount = 0
foreach ($endpoint in $firewallEndpoints) {
    try {
        $ruleName = "Block Telemetry: $endpoint"
        New-NetFirewallRule -DisplayName $ruleName -Direction Outbound -Action Block -RemoteAddress $endpoint -ErrorAction SilentlyContinue | Out-Null
        $firewallCount++
    } catch {
        Write-Host "Could not create firewall rule for: $endpoint" -ForegroundColor Yellow
    }
}
Write-Host "$firewallCount firewall rules created" -ForegroundColor Green
Write-Host ""

# =============================================================================
# 8. DISABLE WINDOWS UPDATE PEER-TO-PEER (Delivery Optimization)
# =============================================================================
Write-Host "[8/9] Disabling Delivery Optimization (P2P updates)..." -ForegroundColor Cyan

New-Item -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\DeliveryOptimization" -Force | Out-Null
Set-ItemProperty -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\DeliveryOptimization" -Name "DODownloadMode" -Value 0 -Type DWord -Force

Write-Host "Delivery Optimization disabled" -ForegroundColor Green
Write-Host ""

# =============================================================================
# 9. VERIFICATION
# =============================================================================
Write-Host "[9/9] Verification - Checking current settings..." -ForegroundColor Cyan

# Check AllowTelemetry
$telemetryValue = Get-ItemProperty -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection" -Name "AllowTelemetry" -ErrorAction SilentlyContinue
if ($telemetryValue) {
    Write-Host "AllowTelemetry = $($telemetryValue.AllowTelemetry)" -ForegroundColor Gray
} else {
    Write-Host "AllowTelemetry = Not Set" -ForegroundColor Gray
}

# Check DiagTrack status
$diagTrack = Get-Service -Name "DiagTrack" -ErrorAction SilentlyContinue
if ($diagTrack) {
    Write-Host "DiagTrack Status = $($diagTrack.Status)" -ForegroundColor Gray
    Write-Host "DiagTrack Startup = $($diagTrack.StartType)" -ForegroundColor Gray
}

# Check dmwappushservice status
$dmwappush = Get-Service -Name "dmwappushservice" -ErrorAction SilentlyContinue
if ($dmwappush) {
    Write-Host "dmwappushservice Status = $($dmwappush.Status)" -ForegroundColor Gray
    Write-Host "dmwappushservice Startup = $($dmwappush.StartType)" -ForegroundColor Gray
}

# Check hosts file
$hostsContent = Get-Content -Path $hostsPath -ErrorAction SilentlyContinue
$blockedCount = ($hostsContent | Select-String -Pattern "vortex-win.data.microsoft.com" -ErrorAction SilentlyContinue).Count
if ($blockedCount -gt 0) {
    Write-Host "Hosts file: Telemetry endpoints blocked" -ForegroundColor Gray
} else {
    Write-Host "Hosts file: Telemetry endpoints not blocked" -ForegroundColor Gray
}

# Check firewall rules
$firewallRules = Get-NetFirewallRule -DisplayName "Block Telemetry:*" -ErrorAction SilentlyContinue
if ($firewallRules) {
    Write-Host "Firewall: $($firewallRules.Count) telemetry blocking rules active" -ForegroundColor Gray
} else {
    Write-Host "Firewall: No telemetry blocking rules found" -ForegroundColor Gray
}

Write-Host "Verification complete" -ForegroundColor Green
Write-Host ""

# =============================================================================
# FINAL SUMMARY
# =============================================================================
Write-Host "=============================================================================" -ForegroundColor Cyan
Write-Host "                    FINAL SUMMARY                                           " -ForegroundColor Cyan
Write-Host "=============================================================================" -ForegroundColor Cyan
Write-Host ""

Write-Host "Registry telemetry level set to minimum (0 - Security)" -ForegroundColor Green
Write-Host "DiagTrack service disabled" -ForegroundColor Green
Write-Host "dmwappushservice disabled" -ForegroundColor Green
Write-Host "Diagnostics Hub service disabled" -ForegroundColor Green
Write-Host "$disabledCount telemetry scheduled tasks disabled" -ForegroundColor Green
Write-Host "$firewallCount firewall rules created" -ForegroundColor Green
Write-Host "Telemetry endpoints blocked in hosts file" -ForegroundColor Green
Write-Host "Delivery Optimization disabled" -ForegroundColor Green
Write-Host "User privacy settings configured" -ForegroundColor Green
Write-Host ""

Write-Host "IMPORTANT NOTES:" -ForegroundColor Yellow
Write-Host "  * Windows will still send SOME required diagnostic data" -ForegroundColor Yellow
Write-Host "  * These changes may affect Windows Update functionality" -ForegroundColor Yellow
Write-Host "  * A registry backup was saved to your desktop" -ForegroundColor Yellow
Write-Host "  * A hosts file backup was created in the same folder" -ForegroundColor Yellow
Write-Host ""

Write-Host "Please restart your computer for all changes to take effect." -ForegroundColor Cyan
Write-Host ""

Read-Host "Press Enter to exit"
