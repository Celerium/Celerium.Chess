function Get-ChessBaseUri {
<#
    .SYNOPSIS
        Shows the Chess.com base URI

    .DESCRIPTION
        The Get-ChessBaseUri cmdlet shows the Chess.com base URI from
        the global variable

    .EXAMPLE
        Get-ChessBaseUri

        Shows the Chess.com base URI value defined in the global variable

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.Chess/site/Internal/Get-ChessBaseUri.html
#>

    [CmdletBinding()]
    param ()

    begin {}

    process {

        if ($ChessModuleBaseUri) { $ChessModuleBaseUri }
        else { Write-Warning 'The Chess.com base URI is not set. Run Add-ChessBaseUri to set the base URI.' }

    }

    end {}

}
