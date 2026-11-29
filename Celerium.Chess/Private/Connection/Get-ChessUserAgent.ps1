function Get-ChessUserAgent {
<#
    .SYNOPSIS
        Shows the Chess.com user agent

    .DESCRIPTION
        The Get-ChessUserAgent cmdlet shows the user agent that is sent with every
        API call from the global variable

    .EXAMPLE
        Get-ChessUserAgent

        Shows the user agent value defined in the global variable

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.Chess/site/Internal/Get-ChessUserAgent.html
#>

    [CmdletBinding()]
    param ()

    begin {}

    process {

        if ($ChessModuleUserAgent) { $ChessModuleUserAgent }
        else { Write-Warning 'The Chess.com user agent is not set. Run Add-ChessUserAgent to set the user agent.' }

    }

    end {}

}
