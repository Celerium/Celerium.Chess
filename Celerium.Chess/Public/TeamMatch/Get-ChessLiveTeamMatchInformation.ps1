function Get-ChessLiveTeamMatchInformation {
<#
    .SYNOPSIS
        Live Team match information

    .DESCRIPTION
        The Get-ChessLiveTeamMatchInformation cmdlet invokes the GET method of the /pub/match/live/{MatchId} endpoint (Live Team match information)

        Get details about a live team match and the players playing that match
        After the match is finished each player has a link to their stats endpoint

    .PARAMETER MatchId
        The ID of the team match

    .EXAMPLE
        Get-ChessLiveTeamMatchInformation -MatchId 5833

        Returns the result of the /pub/match/live/{MatchId} endpoint

    .NOTES
        Endpoint : GET /pub/match/live/{MatchId}

    .LINK
        https://celerium.github.io/Celerium.Chess/site/TeamMatch/Get-ChessLiveTeamMatchInformation.html

    .LINK
        https://www.chess.com/news/view/published-data-api#pubapi-endpoint-matches-live
#>

    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipelineByPropertyName = $true)]
        [ValidateRange(1, [int]::MaxValue)]
        [int]$MatchId
    )

    begin {

        $FunctionName   = $MyInvocation.InvocationName
        $ParameterName  = $FunctionName + '_Parameters' -replace '-', '_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        $ResourceUri = "/pub/match/live/$MatchId"

        $InvokeParams = @{
            Method      = 'GET'
            ResourceUri = $ResourceUri
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-ChessRequest @InvokeParams

    }

    end {}

}
