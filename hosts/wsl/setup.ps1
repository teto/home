$log = Join-Path $PSScriptRoot 'open-12666.log'
Start-Transcript -Path $log -Force | Out-Null
$wsl = '{40E0AC32-46A5-438A-A0B2-2B479E8F2E90}'
try {
    # Windows Defender Firewall (host)
    Get-NetFirewallRule -Name 'WSL-SSH-12666' -EA SilentlyContinue | Remove-NetFirewallRule
    New-NetFirewallRule -Name 'WSL-SSH-12666' -DisplayName 'WSL NixOS SSH (TCP 12666)' `
        -Direction Inbound -Protocol TCP -LocalPort 12666 -Action Allow -Profile Any | Out-Null

    # Hyper-V firewall (WSL mirrored mode)
    Get-NetFirewallHyperVRule -Name 'WSL-SSH-12666' -EA SilentlyContinue | Remove-NetFirewallHyperVRule
    New-NetFirewallHyperVRule -Name 'WSL-SSH-12666' -DisplayName 'WSL NixOS SSH (TCP 12666)' `
        -Direction Inbound -VMCreatorId $wsl -Protocol TCP -LocalPorts 12666 -Action Allow | Out-Null

    'RESULT: OK'
    Get-NetFirewallRule -Name 'WSL-SSH-12666' | Format-List Name,Enabled,Direction,Action,Profile
    Get-NetFirewallHyperVRule -Name 'WSL-SSH-12666' | Format-List Name,Enabled,Direction,Action,Protocol,LocalPorts,VMCreatorId
} catch {
    "RESULT: FAILED - $($_.Exception.Message)"
}
# Stop-Transcript | Out-Null


# Windows Defender Firewall: allow inbound TCP 9931
New-NetFirewallRule -Name 'WSL-TCP-9931' -DisplayName 'WSL NixOS (TCP 9931)' -Direction Inbound -Protocol TCP -LocalPort 9931 -Action Allow -Profile Any

# Hyper-V firewall (WSL mirrored mode): allow inbound TCP 9931 to WSL
New-NetFirewallHyperVRule -Name 'WSL-TCP-9931' -DisplayName 'WSL NixOS (TCP 9931)' -Direction Inbound -VMCreatorId '{40E0AC32-46A5-438A-A0B2-2B479E8F2E90}' -Protocol TCP -LocalPorts 9931 -Action Allow

Then check that both rules exist:

Get-NetFirewallRule -Name 'WSL-TCP-9931' | Format-List Name,Enabled,Direction,Action,Profile
Get-NetFirewallHyperVRule -Name 'WSL-TCP-9931' | Format-List Name,Enabled,Action,Protocol,LocalPorts,VMCreatorId

To undo later:

Remove-NetFirewallRule -Name 'WSL-TCP-9931'
Remove-NetFirewallHyperVRule -Name 'WSL-TCP-9931'
