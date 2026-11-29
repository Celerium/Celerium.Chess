function Get-ChessTournamentRoundGroupInformation {
<#
    .SYNOPSIS
        Tournament round group information

    .DESCRIPTION
        The Get-ChessTournamentRoundGroupInformation cmdlet invokes the GET method of the /pub/tournament/{TournamentId}/{Round}/{Group} endpoint (Tournament round group information)

        Get details about a group of a tournament round, its players, and its games.

    .PARAMETER TournamentId
        The url ID of the tournament
        This is the last part of the tournament url, such as -33rd-chesscom-quick-knockouts-1401-1600

    .PARAMETER Round
        The round of the tournament

    .PARAMETER Group
        The group of the tournament round

    .EXAMPLE
        Get-ChessTournamentRoundGroupInformation -TournamentId '-33rd-chesscom-quick-knockouts-1401-1600' -Round 1 -Group 1

        Returns the result of the /pub/tournament/{TournamentId}/{Round}/{Group} endpoint

    .EXAMPLE
        '-33rd-chesscom-quick-knockouts-1401-1600' | Get-ChessTournamentRoundGroupInformation -Round 1 -Group 1

        Sends each value from the pipeline to the /pub/tournament/{TournamentId}/{Round}/{Group} endpoint

    .NOTES
        Endpoint : GET /pub/tournament/{TournamentId}/{Round}/{Group}

    .LINK
        https://celerium.github.io/Celerium.Chess/site/Tournament/Get-ChessTournamentRoundGroupInformation.html

    .LINK
        https://www.chess.com/news/view/published-data-api#pubapi-endpoint-tournament-round-group
#>

    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true)]
        [ValidatePattern('^[A-Za-z0-9_-]+$')]
        [string]$TournamentId,

        [Parameter(Mandatory = $true, Position = 1, ValueFromPipelineByPropertyName = $true)]
        [ValidateRange(1, [int]::MaxValue)]
        [int]$Round,

        [Parameter(Mandatory = $true, Position = 2, ValueFromPipelineByPropertyName = $true)]
        [ValidateRange(1, [int]::MaxValue)]
        [int]$Group
    )

    begin {

        $FunctionName   = $MyInvocation.InvocationName
        $ParameterName  = $FunctionName + '_Parameters' -replace '-', '_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        $ResourceUri = "/pub/tournament/$([System.Uri]::EscapeDataString($TournamentId))/$Round/$Group"

        $InvokeParams = @{
            Method      = 'GET'
            ResourceUri = $ResourceUri
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-ChessRequest @InvokeParams

    }

    end {}

}
