function Get-ChessCountry {
<#
    .SYNOPSIS
        Country

    .DESCRIPTION
        The Get-ChessCountry cmdlet invokes the GET method of the /pub/country/{CountryCode} endpoint (Country)

        Get additional details about a country.

    .PARAMETER CountryCode
        The 2 letter ISO 3166 country code
        The country code is sent to Chess.com in upper case

    .EXAMPLE
        Get-ChessCountry -CountryCode 'DE'

        Returns the result of the /pub/country/{CountryCode} endpoint

    .EXAMPLE
        'DE' | Get-ChessCountry

        Sends each value from the pipeline to the /pub/country/{CountryCode} endpoint

    .NOTES
        Endpoint : GET /pub/country/{CountryCode}

    .LINK
        https://celerium.github.io/Celerium.Chess/site/Country/Get-ChessCountry.html

    .LINK
        https://www.chess.com/news/view/published-data-api#pubapi-endpoint-country-profile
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

        $ResourceUri = "/pub/country/$([System.Uri]::EscapeDataString($CountryCode.ToUpperInvariant()))"

        $InvokeParams = @{
            Method      = 'GET'
            ResourceUri = $ResourceUri
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-ChessRequest @InvokeParams

    }

    end {}

}
