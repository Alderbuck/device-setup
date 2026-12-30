# Alderbuck Energy - connect this PC to your alderbuck.com account
# Joins the PC to Microsoft Entra ID, which also enrolls it in Rippling, then turns off automatic sign-in.
# Safe to run again. It never asks for, reads or stores a password.
# Run in Terminal (Admin):  irm https://alderbuck.github.io/device-setup/join.ps1 | iex
$WaitMinutes = 20
$Winlogon    = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon'
$Log         = Join-Path $env:PUBLIC 'Documents\alderbuck-device-setup.log'

function Say($text, $color = 'White') {
    Write-Host $text -ForegroundColor $color
    Add-Content -Path $Log -Value ('{0:s}  {1}' -f (Get-Date), $text) -ErrorAction SilentlyContinue
}
function Finish($text, $color) { Say ''; Say $text $color; Read-Host "`nPress Enter to close" | Out-Null; exit }
function Test-Joined { [bool]((dsregcmd /status) -match 'AzureAdJoined\s*:\s*YES') }
function Get-Mdm {
    # Real device-management enrollments have a discovery address; Windows' built-in entries do not.
    Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Enrollments\*' -ErrorAction SilentlyContinue |
        Where-Object { $_.ProviderID -and $_.DiscoveryServiceFullURL }
}
function Disable-AutoLogin {
    Set-ItemProperty $Winlogon -Name AutoAdminLogon -Value '0' -Type String
    foreach ($n in 'DefaultPassword', 'AutoLogonCount', 'ForceAutoLogon') {
        Remove-ItemProperty $Winlogon -Name $n -ErrorAction SilentlyContinue
    }
    Say 'Automatic sign-in is off.' Green
}

$admin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole('Administrators')
if (-not $admin) {
    Write-Host 'This needs an administrator window. Nothing was changed.' -ForegroundColor Yellow
    Write-Host 'Right-click the Start button, choose Terminal (Admin), choose Yes, then paste the same line there.' -ForegroundColor Yellow
    return
}

$Host.UI.RawUI.WindowTitle = 'Alderbuck device setup'
Say 'Alderbuck device setup' Cyan
$edition = (Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion').EditionID
$os = (Get-CimInstance Win32_OperatingSystem).Caption
Say "This PC: $env:COMPUTERNAME, $os"
if ($edition -like 'Core*') {
    Finish 'This PC is still on Windows 11 Home. Finish the upgrade to Windows 11 Pro (step 1), then run this again. Nothing was changed.' Yellow
}

if (Test-Joined) {
    Say 'This PC is already connected to Entra ID.' Green
} else {
    $mdm = Get-Mdm
    if ($mdm) {
        Say "This PC is already enrolled in device management: $(($mdm.ProviderID | Select-Object -Unique) -join ', ')" Yellow
        Start-Process 'ms-settings:workplace'
        Finish 'In the Settings window, open that connection and choose Disconnect. Then run this again.' Yellow
    }
    Say ''
    Say 'A sign-in window will open. Sign in with your alderbuck.com email, approve the prompt on your phone, then choose Join.' Cyan
    Say 'Leave this window open. It continues by itself.'
    Start-Process 'ms-device-enrollment:?mode=aadj'
    $stop = (Get-Date).AddMinutes($WaitMinutes)
    while (-not (Test-Joined)) {
        if ((Get-Date) -gt $stop) { Finish 'The PC was not joined in time. Nothing else was changed. Run this again, or contact the IT Administrator.' Yellow }
        Start-Sleep -Seconds 5
    }
    Say 'Connected to Entra ID.' Green
}

Say 'Checking device management (up to 3 minutes)...'
$stop = (Get-Date).AddMinutes(3)
while (-not ($mdm = Get-Mdm) -and (Get-Date) -lt $stop) { Start-Sleep -Seconds 5 }
if ($mdm) { Say "Enrolled in: $(($mdm.ProviderID | Select-Object -Unique) -join ', ')" Green }
else { Say 'Device management has not shown up yet. Tell the IT Administrator, and include this message.' Yellow }

Disable-AutoLogin
Say ''
Say 'Done. After the restart, choose Other user and sign in with your alderbuck.com email and password.' Green
Say 'You will get a new, empty desktop. Your old files are still under your previous account on this PC.'
if ((Read-Host "`nSave your work first. Type R to restart now, or press Enter to restart later") -eq 'R') { Restart-Computer -Force }
