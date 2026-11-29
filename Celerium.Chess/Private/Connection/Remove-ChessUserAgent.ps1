function Remove-ChessUserAgent {
<#
    .SYNOPSIS
        Removes the Chess.com user agent global variables

    .DESCRIPTION
        The Remove-ChessUserAgent cmdlet removes the Chess.com user agent & contact
        information from the global variables

        Requests are sent with the default PowerShell user agent until Add-ChessUserAgent is run again

    .EXAMPLE
        Remove-ChessUserAgent

        Removes the Chess.com user agent & contact information from the global variables

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.Chess/site/Internal/Remove-ChessUserAgent.html
#>

    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'None')]
    param ()

    begin {}

    process {

        if ($ChessModuleUserAgent) {
            if ($PSCmdlet.ShouldProcess('ChessModuleUserAgent')) {
                Remove-Variable -Name 'ChessModuleUserAgent' -Scope Global -Force
                Remove-Variable -Name 'ChessModuleContact' -Scope Global -Force -ErrorAction SilentlyContinue
            }
        }
        else { Write-Warning 'The Chess.com user agent variable is not set. Nothing to remove' }

    }

    end {}

}
