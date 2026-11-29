function Get-ChessClubTeamMatches {
<#
    .SYNOPSIS
        Club Team Matches

    .DESCRIPTION
        The Get-ChessClubTeamMatches cmdlet invokes the GET method of the /pub/club/{ClubId}/matches endpoint (Club Team Matches)

        Get the daily and club matches of a club grouped by status (registered, in progress, finished).

    .PARAMETER ClubId
        The url ID of the club
        This is the last part of the club url, such as pro-chess-league-late-qualifier

    .EXAMPLE
        Get-ChessClubTeamMatches -ClubId 'pro-chess-league-late-qualifier'

        Returns the result of the /pub/club/{ClubId}/matches endpoint

    .EXAMPLE
        'pro-chess-league-late-qualifier' | Get-ChessClubTeamMatches

        Sends each value from the pipeline to the /pub/club/{ClubId}/matches endpoint

    .NOTES
        Endpoint : GET /pub/club/{ClubId}/matches

    .LINK
        https://celerium.github.io/Celerium.Chess/site/Club/Get-ChessClubTeamMatches.html

    .LINK
        https://www.chess.com/news/view/published-data-api#pubapi-endpoint-club-matches
#>

    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true)]
        [ValidatePattern('^[A-Za-z0-9_-]+$')]
        [string]$ClubId
    )

    begin {

        $FunctionName   = $MyInvocation.InvocationName
        $ParameterName  = $FunctionName + '_Parameters' -replace '-', '_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        $ResourceUri = "/pub/club/$([System.Uri]::EscapeDataString($ClubId))/matches"

        $InvokeParams = @{
            Method      = 'GET'
            ResourceUri = $ResourceUri
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-ChessRequest @InvokeParams

    }

    end {}

}
