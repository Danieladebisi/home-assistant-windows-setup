# Home Assistant on Windows - Step 1: install WSL2 (run as Administrator)
# Enables the required Windows features, installs the current official WSL
# package for this PC's CPU architecture, and writes a mirrored-networking
# .wslconfig so Home Assistant can see the home LAN.
# Pure ASCII on purpose (Windows PowerShell 5.1 misreads UTF-8 scripts).

$ErrorActionPreference = "Stop"

# Must be elevated
$isAdmin = ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    Write-Host "Please right-click PowerShell and choose 'Run as administrator', then run this script again."
    exit 1
}

Write-Host "Enabling Windows features (WSL + Virtual Machine Platform)..."
dism /online /enable-feature /featurename:Microsoft-Windows-Subsystem-Linux /all /norestart
dism /online /enable-feature /featurename:VirtualMachinePlatform /all /norestart

# Pick the right WSL installer for this CPU
$arch = $env:PROCESSOR_ARCHITECTURE
if ($arch -eq "ARM64") { $assetArch = "arm64" } else { $assetArch = "x64" }
Write-Host "CPU architecture: $arch - fetching the $assetArch WSL package..."

# Latest official WSL release from Microsoft's GitHub
$release = Invoke-RestMethod -Uri "https://api.github.com/repos/microsoft/WSL/releases/latest"
$asset = $release.assets | Where-Object { $_.name -like "*$assetArch.msi" } | Select-Object -First 1
if (-not $asset) { Write-Host "Could not find a WSL .msi for $assetArch in the latest release."; exit 1 }

$msi = Join-Path $env:TEMP $asset.name
Invoke-WebRequest -Uri $asset.browser_download_url -OutFile $msi
Write-Host "Installing $($asset.name)..."
Start-Process msiexec.exe -ArgumentList "/i", $msi, "/quiet", "/norestart" -Wait

# Mirrored networking: WSL (and Home Assistant) joins the home LAN directly,
# so local device discovery works. Written to the current user's profile.
$wslConfig = Join-Path $env:USERPROFILE ".wslconfig"
@"
[wsl2]
networkingMode=mirrored
"@ | Set-Content -Path $wslConfig -Encoding ASCII
Write-Host "Wrote $wslConfig (networkingMode=mirrored)"

# Keep the hub awake on AC power
powercfg /change standby-timeout-ac 0
Write-Host "AC sleep disabled (the PC must stay on to run your smart home)."

Write-Host ""
Write-Host "Step 1 done. RESTART the PC now, then run:"
Write-Host "  wsl --install -d Ubuntu-24.04"
Write-Host "and continue with 2-install-home-assistant.sh (see README.md)."
