function Get-ChessTeamMatchInformation {
<#
    .SYNOPSIS
        Team match information

    .DESCRIPTION
        The Get-ChessTeamMatchInformation cmdlet invokes the GET method of the /pub/match/{MatchId} endpoint (Team match information)

        Get details about a daily team match and the players playing that match
        After the match is finished each player has a link to their stats endpoint

    .PARAMETER MatchId
        The ID of the team match

    .EXAMPLE
        Get-ChessTeamMatchInformation -MatchId 53

        Returns the result of the /pub/match/{MatchId} endpoint

    .NOTES
        Endpoint : GET /pub/match/{MatchId}

    .LINK
        https://celerium.github.io/Celerium.Chess/site/TeamMatch/Get-ChessTeamMatchInformation.html

    .LINK
        https://www.chess.com/news/view/published-data-api#pubapi-endpoint-match-profile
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

        $ResourceUri = "/pub/match/$MatchId"

        $InvokeParams = @{
            Method      = 'GET'
            ResourceUri = $ResourceUri
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-ChessRequest @InvokeParams

    }

    end {}

}
