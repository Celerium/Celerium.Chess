function Add-ChessUserAgent {
<#
    .SYNOPSIS
        Sets the user agent used for the Chess.com API connection

    .DESCRIPTION
        The Add-ChessUserAgent cmdlet builds the user agent that is sent with every API call

        Chess.com recommends that every application sends a recognizable user agent that
        contains contact information. If abnormal or suspicious activity is detected Chess.com
        will try to contact the owner of the application before blocking it

        The default user agent is set when the module is imported and does not contain contact information

    .PARAMETER Contact
        Contact information that is added to the user agent such as an email address or a username

        Example: me@example.com

    .EXAMPLE
        Add-ChessUserAgent -Contact 'me@example.com'

        The user agent will be similar to:
            Celerium.Chess/1.1.0 (PowerShell/7.5.0; Windows; contact: me@example.com)

    .EXAMPLE
        Add-ChessUserAgent

        Resets the user agent to the default without any contact information

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.Chess/site/Internal/Add-ChessUserAgent.html
#>

    [CmdletBinding()]
    [Alias('Set-ChessUserAgent')]
    param (
        [Parameter(Mandatory = $false, ValueFromPipeline = $true, Position = 0)]
        [ValidatePattern('^[^\r\n]*$')]
        [string]$Contact
    )

    begin {

        # The module version is not set yet while the module is being imported, so it is read from the manifest
        $Module         = $MyInvocation.MyCommand.Module
        $ModuleVersion  = if ($Module.Version -and $Module.Version -gt [version]'0.0') { $Module.Version.ToString() } else { $null }

        if (-not $ModuleVersion -and $Module.ModuleBase) {
            $ManifestPath = Join-Path -Path $Module.ModuleBase -ChildPath 'Celerium.Chess.psd1'
            if (Test-Path -Path $ManifestPath -PathType Leaf) { $ModuleVersion = (Import-PowerShellDataFile -Path $ManifestPath).ModuleVersion }
        }

        if (-not $ModuleVersion) { $ModuleVersion = '0.0.0' }

        $Platform = if ($PSEdition -eq 'Desktop') { 'Windows' }
                    elseif ($IsWindows) { 'Windows' }
                    elseif ($IsMacOS)   { 'macOS' }
                    elseif ($IsLinux)   { 'Linux' }
                    else                { 'Unknown' }

    }

    process {

        $Details = @("PowerShell/$($PSVersionTable.PSVersion)", $Platform)
        if ($Contact -and $Contact.Trim()) { $Details += "contact: $($Contact.Trim())" }

        $UserAgent = "Celerium.Chess/$ModuleVersion ($($Details -join '; '))"

        Write-Verbose "Using user agent: [ $UserAgent ]"
        Set-Variable -Name 'ChessModuleContact'     -Value $(if ($Contact) { $Contact.Trim() } else { $null }) -Scope Global -Force -Confirm:$false -WhatIf:$false
        Set-Variable -Name 'ChessModuleUserAgent'   -Value $UserAgent -Scope Global -Force -Confirm:$false -WhatIf:$false

    }

    end {}

}
