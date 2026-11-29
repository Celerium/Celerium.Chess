function Get-ChessClubMembers {
<#
    .SYNOPSIS
        Club Members

    .DESCRIPTION
        The Get-ChessClubMembers cmdlet invokes the GET method of the /pub/club/{ClubId}/members endpoint (Club Members)

        Get the members of a club grouped by their activity level (weekly, monthly, all time).

    .PARAMETER ClubId
        The url ID of the club
        This is the last part of the club url, such as pro-chess-league-late-qualifier

    .EXAMPLE
        Get-ChessClubMembers -ClubId 'pro-chess-league-late-qualifier'

        Returns the result of the /pub/club/{ClubId}/members endpoint

    .EXAMPLE
        'pro-chess-league-late-qualifier' | Get-ChessClubMembers

        Sends each value from the pipeline to the /pub/club/{ClubId}/members endpoint

    .NOTES
        Endpoint : GET /pub/club/{ClubId}/members

    .LINK
        https://celerium.github.io/Celerium.Chess/site/Club/Get-ChessClubMembers.html

    .LINK
        https://www.chess.com/news/view/published-data-api#pubapi-endpoint-club-members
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

        $ResourceUri = "/pub/club/$([System.Uri]::EscapeDataString($ClubId))/members"

        $InvokeParams = @{
            Method      = 'GET'
            ResourceUri = $ResourceUri
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-ChessRequest @InvokeParams

    }

    end {}

}
