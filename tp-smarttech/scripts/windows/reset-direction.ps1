#Requires -RunAsAdministrator
$ErrorActionPreference = 'SilentlyContinue'

Remove-SmbShare -Name 'Direction' -Force
Get-NetFirewallRule -DisplayName 'TP SMB 445 reseau TP' | Remove-NetFirewallRule
Remove-LocalUser -Name 'dg'
Remove-LocalGroup -Name 'Direction'
Remove-Item -Path 'C:\Partages\Direction' -Recurse -Force
Get-DnsClientNrptRule | Where-Object { $_.Namespace -contains '.glsi.lan' } |
    Remove-DnsClientNrptRule -Force
Remove-NetIPAddress -IPAddress 192.168.56.1 -Confirm:$false

Write-Host 'PC-WIN remis en etat.' -ForegroundColor Green
Get-SmbShare
