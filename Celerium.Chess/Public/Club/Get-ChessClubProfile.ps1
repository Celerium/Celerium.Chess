function Get-ChessClubProfile {
<#
    .SYNOPSIS
        Club Profile

    .DESCRIPTION
        The Get-ChessClubProfile cmdlet invokes the GET method of the /pub/club/{ClubId} endpoint (Club Profile)

        Get additional details about a club.

    .PARAMETER ClubId
        The url ID of the club
        This is the last part of the club url, such as pro-chess-league-late-qualifier

    .EXAMPLE
        Get-ChessClubProfile -ClubId 'pro-chess-league-late-qualifier'

        Returns the result of the /pub/club/{ClubId} endpoint

    .EXAMPLE
        'pro-chess-league-late-qualifier' | Get-ChessClubProfile

        Sends each value from the pipeline to the /pub/club/{ClubId} endpoint

    .NOTES
        Endpoint : GET /pub/club/{ClubId}

    .LINK
        https://celerium.github.io/Celerium.Chess/site/Club/Get-ChessClubProfile.html

    .LINK
        https://www.chess.com/news/view/published-data-api#pubapi-endpoint-club-profile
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

        $ResourceUri = "/pub/club/$([System.Uri]::EscapeDataString($ClubId))"

        $InvokeParams = @{
            Method      = 'GET'
            ResourceUri = $ResourceUri
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-ChessRequest @InvokeParams

    }

    end {}

}
