function Get-ChessCountryPlayers {
<#
    .SYNOPSIS
        Country Players

    .DESCRIPTION
        The Get-ChessCountryPlayers cmdlet invokes the GET method of the /pub/country/{CountryCode}/players endpoint (Country Players)

        Get the usernames of the players who identify themselves as being in a country.

    .PARAMETER CountryCode
        The 2 letter ISO 3166 country code
        The country code is sent to Chess.com in upper case

    .EXAMPLE
        Get-ChessCountryPlayers -CountryCode 'DE'

        Returns the result of the /pub/country/{CountryCode}/players endpoint

    .EXAMPLE
        'DE' | Get-ChessCountryPlayers

        Sends each value from the pipeline to the /pub/country/{CountryCode}/players endpoint

    .NOTES
        Endpoint : GET /pub/country/{CountryCode}/players

    .LINK
        https://celerium.github.io/Celerium.Chess/site/Country/Get-ChessCountryPlayers.html

    .LINK
        https://www.chess.com/news/view/published-data-api#pubapi-endpoint-country-players
#>

    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true)]
        [ValidatePattern('^[A-Za-z]{2}$')]
        [string]$CountryCode
    )

    begin {

        $FunctionName   = $MyInvocation.InvocationName
        $ParameterName  = $FunctionName + '_Parameters' -replace '-', '_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        $ResourceUri = "/pub/country/$([System.Uri]::EscapeDataString($CountryCode.ToUpperInvariant()))/players"

        $InvokeParams = @{
            Method      = 'GET'
            ResourceUri = $ResourceUri
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-ChessRequest @InvokeParams

    }

    end {}

}
