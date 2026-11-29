function Get-ChessPlayerTeamMatches {
<#
    .SYNOPSIS
        Player Team Matches

    .DESCRIPTION
        The Get-ChessPlayerTeamMatches cmdlet invokes the GET method of the /pub/player/{Username}/matches endpoint (Player Team Matches)

        Get the team matches a player has attended, is participating in, or is registered for.

    .PARAMETER Username
        The Chess.com username of the player
        The username is not case sensitive, it is sent to Chess.com in lower case

    .EXAMPLE
        Get-ChessPlayerTeamMatches -Username 'erik'

        Returns the result of the /pub/player/{Username}/matches endpoint

    .EXAMPLE
        'erik' | Get-ChessPlayerTeamMatches

        Sends each value from the pipeline to the /pub/player/{Username}/matches endpoint

    .NOTES
        Endpoint : GET /pub/player/{Username}/matches

    .LINK
        https://celerium.github.io/Celerium.Chess/site/Player/Get-ChessPlayerTeamMatches.html

    .LINK
        https://www.chess.com/news/view/published-data-api#pubapi-endpoint-player-matches
#>

    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true)]
        [ValidatePattern('^[A-Za-z0-9_-]+$')]
        [string]$Username
    )

    begin {

        $FunctionName   = $MyInvocation.InvocationName
        $ParameterName  = $FunctionName + '_Parameters' -replace '-', '_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        $ResourceUri = "/pub/player/$([System.Uri]::EscapeDataString($Username.ToLowerInvariant()))/matches"

        $InvokeParams = @{
            Method      = 'GET'
            ResourceUri = $ResourceUri
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-ChessRequest @InvokeParams

    }

    end {}

}
