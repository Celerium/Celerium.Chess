function Get-ChessTournamentRoundInformation {
<#
    .SYNOPSIS
        Tournament round information

    .DESCRIPTION
        The Get-ChessTournamentRoundInformation cmdlet invokes the GET method of the /pub/tournament/{TournamentId}/{Round} endpoint (Tournament round information)

        Get details about a round of a tournament.

    .PARAMETER TournamentId
        The url ID of the tournament
        This is the last part of the tournament url, such as -33rd-chesscom-quick-knockouts-1401-1600

    .PARAMETER Round
        The round of the tournament

    .EXAMPLE
        Get-ChessTournamentRoundInformation -TournamentId '-33rd-chesscom-quick-knockouts-1401-1600' -Round 1

        Returns the result of the /pub/tournament/{TournamentId}/{Round} endpoint

    .EXAMPLE
        '-33rd-chesscom-quick-knockouts-1401-1600' | Get-ChessTournamentRoundInformation -Round 1

        Sends each value from the pipeline to the /pub/tournament/{TournamentId}/{Round} endpoint

    .NOTES
        Endpoint : GET /pub/tournament/{TournamentId}/{Round}

    .LINK
        https://celerium.github.io/Celerium.Chess/site/Tournament/Get-ChessTournamentRoundInformation.html

    .LINK
        https://www.chess.com/news/view/published-data-api#pubapi-endpoint-tournament-round
#>

    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true)]
        [ValidatePattern('^[A-Za-z0-9_-]+$')]
        [string]$TournamentId,

        [Parameter(Mandatory = $true, Position = 1, ValueFromPipelineByPropertyName = $true)]
        [ValidateRange(1, [int]::MaxValue)]
        [int]$Round
    )

    begin {

        $FunctionName   = $MyInvocation.InvocationName
        $ParameterName  = $FunctionName + '_Parameters' -replace '-', '_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        $ResourceUri = "/pub/tournament/$([System.Uri]::EscapeDataString($TournamentId))/$Round"

        $InvokeParams = @{
            Method      = 'GET'
            ResourceUri = $ResourceUri
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-ChessRequest @InvokeParams

    }

    end {}

}
