function Get-ChessTournamentInformation {
<#
    .SYNOPSIS
        Tournament information

    .DESCRIPTION
        The Get-ChessTournamentInformation cmdlet invokes the GET method of the /pub/tournament/{TournamentId} endpoint (Tournament information)

        Get details about a daily, live, or arena tournament.

    .PARAMETER TournamentId
        The url ID of the tournament
        This is the last part of the tournament url, such as -33rd-chesscom-quick-knockouts-1401-1600

    .EXAMPLE
        Get-ChessTournamentInformation -TournamentId '-33rd-chesscom-quick-knockouts-1401-1600'

        Returns the result of the /pub/tournament/{TournamentId} endpoint

    .EXAMPLE
        '-33rd-chesscom-quick-knockouts-1401-1600' | Get-ChessTournamentInformation

        Sends each value from the pipeline to the /pub/tournament/{TournamentId} endpoint

    .NOTES
        Endpoint : GET /pub/tournament/{TournamentId}

    .LINK
        https://celerium.github.io/Celerium.Chess/site/Tournament/Get-ChessTournamentInformation.html

    .LINK
        https://www.chess.com/news/view/published-data-api#pubapi-endpoint-tournament-profile
#>

    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true)]
        [ValidatePattern('^[A-Za-z0-9_-]+$')]
        [string]$TournamentId
    )

    begin {

        $FunctionName   = $MyInvocation.InvocationName
        $ParameterName  = $FunctionName + '_Parameters' -replace '-', '_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        $ResourceUri = "/pub/tournament/$([System.Uri]::EscapeDataString($TournamentId))"

        $InvokeParams = @{
            Method      = 'GET'
            ResourceUri = $ResourceUri
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-ChessRequest @InvokeParams

    }

    end {}

}
