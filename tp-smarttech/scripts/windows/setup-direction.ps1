#Requires -RunAsAdministrator
$ErrorActionPreference = 'Stop'
$Groupe = 'Direction'
$Utilisateur = 'dg'
$Dossier = 'C:\Partages\Direction'
$Partage = 'Direction'
$Regle = 'TP SMB 445 reseau TP'
if (-not (Get-LocalGroup -Name $Groupe -ErrorAction SilentlyContinue)) {
New-LocalGroup -Name $Groupe -Description 'Direction SMARTTECH' | Out-Null
}
if (-not (Get-LocalUser -Name $Utilisateur -ErrorAction SilentlyContinue)) {
$mdp = Read-Host "Mot de passe de $Utilisateur" -AsSecureString
New-LocalUser -Name $Utilisateur -Password $mdp -PasswordNeverExpires | Out-Null
}
$membres = Get-LocalGroupMember -Group $Groupe -ErrorAction SilentlyContinue
if (-not ($membres | Where-Object { $_.Name -like "*\$Utilisateur" })) {
Add-LocalGroupMember -Group $Groupe -Member $Utilisateur
}
New-Item -ItemType Directory -Path $Dossier -Force | Out-Null
icacls $Dossier /inheritance:r `
/grant "*S-1-5-32-544:(OI)(CI)F" "*S-1-5-18:(OI)(CI)F" "${Groupe}:(OI)(CI)M" | Out-Null
Set-SmbServerConfiguration -EnableSMB1Protocol $false -RequireSecuritySignature $true -Force
if (-not (Get-SmbShare -Name $Partage -ErrorAction SilentlyContinue)) {
New-SmbShare -Name $Partage -Path $Dossier -FullAccess $Groupe -EncryptData $true | Out-Null
}
if (-not (Get-NetFirewallRule -DisplayName $Regle -ErrorAction SilentlyContinue)) {
New-NetFirewallRule -DisplayName $Regle -Direction Inbound -Protocol TCP -LocalPort 445 `
-RemoteAddress 192.168.56.0/24 -Action Allow -Profile Any | Out-Null
}
Write-Host "Partage $Partage pret." -ForegroundColor Green
Get-SmbShareAccess -Name $Partage