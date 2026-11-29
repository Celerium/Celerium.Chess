function Add-ChessBaseUri {
<#
    .SYNOPSIS
        Sets the base URI for the Chess.com API connection

    .DESCRIPTION
        The Add-ChessBaseUri cmdlet sets the base URI which is used
        to construct the full URI for all API calls

        Only the scheme and host are kept, the API paths such as /pub/player
        are added by each function

        The default base URI (https://api.chess.com) is set when the module is imported

    .PARAMETER BaseUri
        Sets the base URI for the Chess.com API connection

        The base URI must be an absolute https url

        Example: https://api.chess.com

    .EXAMPLE
        Add-ChessBaseUri -BaseUri 'https://api.chess.com'

        The base URI will use https://api.chess.com

    .EXAMPLE
        'https://api.chess.com/pub/player/erik' | Add-ChessBaseUri

        The base URI is passed in from the pipeline and only the scheme & host are kept
        https://api.chess.com

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.Chess/site/Internal/Add-ChessBaseUri.html
#>

    [CmdletBinding()]
    [Alias('Set-ChessBaseUri')]
    param (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true, Position = 0)]
        [ValidateNotNullOrEmpty()]
        [string]$BaseUri
    )

    begin {}

    process {

        $ParsedUri = $null
        if (-not [System.Uri]::TryCreate($BaseUri.Trim(), [System.UriKind]::Absolute, [ref]$ParsedUri) -or $ParsedUri.Scheme -ne 'https') {
            throw "The base URI [ $BaseUri ] is not valid, it must be an absolute https url such as https://api.chess.com"
        }

        $NormalizedUri = $ParsedUri.GetLeftPart([System.UriPartial]::Authority)

        Write-Verbose "Using URI: [ $NormalizedUri ]"
        Set-Variable -Name 'ChessModuleBaseUri' -Value $NormalizedUri -Scope Global -Force -Confirm:$false -WhatIf:$false

    }

    end {}

}
