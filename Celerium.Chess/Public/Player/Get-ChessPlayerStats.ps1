function Get-ChessPlayerStats {
<#
    .SYNOPSIS
        Player Stats

    .DESCRIPTION
        The Get-ChessPlayerStats cmdlet invokes the GET method of the /pub/player/{Username}/stats endpoint (Player Stats)

        Get ratings, win/loss, and other stats about a player's game play, tactics, lessons, and Puzzle Rush score.

    .PARAMETER Username
        The Chess.com username of the player
        The username is not case sensitive, it is sent to Chess.com in lower case

    .EXAMPLE
        Get-ChessPlayerStats -Username 'erik'

        Returns the result of the /pub/player/{Username}/stats endpoint

    .EXAMPLE
        'erik' | Get-ChessPlayerStats

        Sends each value from the pipeline to the /pub/player/{Username}/stats endpoint

    .NOTES
        Endpoint : GET /pub/player/{Username}/stats

    .LINK
        https://celerium.github.io/Celerium.Chess/site/Player/Get-ChessPlayerStats.html

    .LINK
        https://www.chess.com/news/view/published-data-api#pubapi-endpoint-player-stats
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

        $ResourceUri = "/pub/player/$([System.Uri]::EscapeDataString($Username.ToLowerInvariant()))/stats"

        $InvokeParams = @{
            Method      = 'GET'
            ResourceUri = $ResourceUri
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-ChessRequest @InvokeParams

    }

    end {}

}
