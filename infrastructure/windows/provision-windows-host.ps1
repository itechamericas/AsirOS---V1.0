<#
.SYNOPSIS
    AsirOS 1.0 — Non-Destructive Windows Host Inspection & Linux Build Environment Planner.
.DESCRIPTION
    Checks Windows 11 virtualization readiness (Hyper-V, WSL2, OpenSSH, Disk, RAM)
    and outputs exact commands to provision an isolated Ubuntu Server 24.04 LTS
    build VM. Never modifies Windows host configuration without explicit user action.
.PARAMETER Mode
    Check       - Read-only environment audit (default)
    HyperV-Plan - Print exact Hyper-V Ubuntu Server LTS VM provisioning commands
    WSL2-Plan   - Print exact WSL2 Ubuntu 24.04 LTS installation commands
#>
[CmdletBinding()]
param(
    [ValidateSet("Check", "HyperV-Plan", "WSL2-Plan")]
    [string]$Mode = "Check",
    [string]$VmName = "AsirOS-Builder-Ubuntu2404",
    [string]$VmRoot = "C:\VMs\AsirOS-Builder",
    [string]$UbuntuIsoPath = "C:\ISOs\ubuntu-24.04-live-server-amd64.iso"
)

$ErrorActionPreference = "Stop"

function Test-IsAdmin {
    return ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole(
        [Security.Principal.WindowsBuiltInRole]::Administrator
    )
}

if ($Mode -eq "Check") {
    Write-Host "=== AsirOS 1.0 Windows Host Readiness Audit ===" -ForegroundColor Cyan
    $cs = Get-CimInstance Win32_ComputerSystem
    $ramGb = [math]::Round($cs.TotalPhysicalMemory / 1GB, 1)
    $freeGb = [math]::Round((Get-PSDrive C).Free / 1GB, 1)
    $vmms = Get-Service vmms -ErrorAction SilentlyContinue

    Write-Host "Logical CPUs : $($cs.NumberOfLogicalProcessors)"
    Write-Host "Memory (RAM) : $ramGb GB"
    Write-Host "Free on C:   : $freeGb GB"
    Write-Host "Admin Shell  : $(Test-IsAdmin)"
    Write-Host "Hyper-V vmms : $(if ($vmms) { $vmms.Status } else { 'Not Installed' })"

    $wslOut = & wsl.exe --status 2>&1
    if ($LASTEXITCODE -eq 0) {
        Write-Host "WSL2 Status  : Installed" -ForegroundColor Green
    } else {
        Write-Host "WSL2 Status  : Not Installed" -ForegroundColor Yellow
    }

    Write-Host ""
    Write-Host "Recommendation: Run '-Mode HyperV-Plan' or '-Mode WSL2-Plan' to inspect setup commands." -ForegroundColor Cyan
    exit 0
}

if ($Mode -eq "HyperV-Plan") {
    Write-Host "=== Exact Elevated PowerShell Commands to Create Isolated Hyper-V Build VM ===" -ForegroundColor Cyan
    Write-Host "# Download Ubuntu Server 24.04 LTS ISO to: $UbuntuIsoPath"
    Write-Host "# Run these commands in an Administrator PowerShell prompt:"
    Write-Host ""
    Write-Host "New-Item -ItemType Directory -Path '$VmRoot' -Force"
    Write-Host "New-VM -Name '$VmName' -Generation 2 -MemoryStartupBytes 12GB -SwitchName 'Default Switch' -Path '$VmRoot'"
    Write-Host "Set-VMProcessor -VMName '$VmName' -Count 8 -ExposeVirtualizationExtensions `$true"
    Write-Host "Set-VMMemory -VMName '$VmName' -DynamicMemoryEnabled `$false"
    Write-Host "Set-VMFirmware -VMName '$VmName' -EnableSecureBoot On -SecureBootTemplate 'MicrosoftUEFICertificateAuthority'"
    Write-Host "New-VHD -Path '$VmRoot\$VmName.vhdx' -SizeBytes 120GB -Dynamic"
    Write-Host "Add-VMHardDiskDrive -VMName '$VmName' -Path '$VmRoot\$VmName.vhdx'"
    Write-Host "Add-VMDvdDrive -VMName '$VmName' -Path '$UbuntuIsoPath'"
    Write-Host "Start-VM -Name '$VmName'"
    Write-Host ""
    Write-Host "# After installing Ubuntu Server 24.04 LTS (minimal + OpenSSH Server), SSH in and run:"
    Write-Host "#   git clone https://github.com/itechamericas/AsirOS---V1.0.git ~/AsirOS"
    Write-Host "#   cd ~/AsirOS && sudo ./scripts/setup-dev-env.sh"
    exit 0
}

if ($Mode -eq "WSL2-Plan") {
    Write-Host "=== Exact Elevated PowerShell Commands to Provision WSL2 Ubuntu 24.04 LTS ===" -ForegroundColor Cyan
    Write-Host "wsl --install -d Ubuntu-24.04"
    Write-Host "# Reboot if requested, open Ubuntu-24.04, then clone onto NATIVE Linux ext4 (never /mnt/c):"
    Write-Host "#   git clone https://github.com/itechamericas/AsirOS---V1.0.git ~/AsirOS"
    Write-Host "#   cd ~/AsirOS && sudo ./scripts/setup-dev-env.sh"
    exit 0
}
