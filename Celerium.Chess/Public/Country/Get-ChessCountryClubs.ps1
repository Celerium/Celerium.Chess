function Get-ChessCountryClubs {
<#
    .SYNOPSIS
        Country Clubs

    .DESCRIPTION
        The Get-ChessCountryClubs cmdlet invokes the GET method of the /pub/country/{CountryCode}/clubs endpoint (Country Clubs)

        Get the urls of the clubs that are in or associated with a country.

    .PARAMETER CountryCode
        The 2 letter ISO 3166 country code
        The country code is sent to Chess.com in upper case

    .EXAMPLE
        Get-ChessCountryClubs -CountryCode 'DE'

        Returns the result of the /pub/country/{CountryCode}/clubs endpoint

    .EXAMPLE
        'DE' | Get-ChessCountryClubs

        Sends each value from the pipeline to the /pub/country/{CountryCode}/clubs endpoint

    .NOTES
        Endpoint : GET /pub/country/{CountryCode}/clubs

    .LINK
        https://celerium.github.io/Celerium.Chess/site/Country/Get-ChessCountryClubs.html

    .LINK
        https://www.chess.com/news/view/published-data-api#pubapi-endpoint-country-clubs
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

        $ResourceUri = "/pub/country/$([System.Uri]::EscapeDataString($CountryCode.ToUpperInvariant()))/clubs"

        $InvokeParams = @{
            Method      = 'GET'
            ResourceUri = $ResourceUri
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-ChessRequest @InvokeParams

    }

    end {}

}
