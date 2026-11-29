function Get-ChessTeamMatchBoardInformation {
<#
    .SYNOPSIS
        Team match board information

    .DESCRIPTION
        The Get-ChessTeamMatchBoardInformation cmdlet invokes the GET method of the /pub/match/{MatchId}/{Board} endpoint (Team match board information)

        Get details about a board of a daily team match
        Only in-progress or finished games are included, so there may be one or two games

    .PARAMETER MatchId
        The ID of the team match

    .PARAMETER Board
        The board number of the team match

    .EXAMPLE
        Get-ChessTeamMatchBoardInformation -MatchId 53 -Board 1

        Returns the result of the /pub/match/{MatchId}/{Board} endpoint

    .NOTES
        Endpoint : GET /pub/match/{MatchId}/{Board}

    .LINK
        https://celerium.github.io/Celerium.Chess/site/TeamMatch/Get-ChessTeamMatchBoardInformation.html

    .LINK
        https://www.chess.com/news/view/published-data-api#pubapi-endpoint-match-board
#>

    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipelineByPropertyName = $true)]
        [ValidateRange(1, [int]::MaxValue)]
        [int]$MatchId,

        [Parameter(Mandatory = $true, Position = 1, ValueFromPipelineByPropertyName = $true)]
        [ValidateRange(1, [int]::MaxValue)]
        [int]$Board
    )

    begin {

        $FunctionName   = $MyInvocation.InvocationName
        $ParameterName  = $FunctionName + '_Parameters' -replace '-', '_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        $ResourceUri = "/pub/match/$MatchId/$Board"

        $InvokeParams = @{
            Method      = 'GET'
            ResourceUri = $ResourceUri
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-ChessRequest @InvokeParams

    }

    end {}

}
