function Remove-ChessBaseUri {
<#
    .SYNOPSIS
        Removes the Chess.com base URI global variable

    .DESCRIPTION
        The Remove-ChessBaseUri cmdlet removes the Chess.com base URI from
        the global variable

        Requests cannot be sent until a base URI is set again with Add-ChessBaseUri

    .EXAMPLE
        Remove-ChessBaseUri

        Removes the Chess.com base URI value from the global variable

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.Chess/site/Internal/Remove-ChessBaseUri.html
#>

    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'None')]
    param ()

    begin {}

    process {

        if ($ChessModuleBaseUri) {
            if ($PSCmdlet.ShouldProcess('ChessModuleBaseUri')) {
                Remove-Variable -Name 'ChessModuleBaseUri' -Scope Global -Force
            }
        }
        else { Write-Warning 'The Chess.com base URI variable is not set. Nothing to remove' }

    }

    end {}

}
