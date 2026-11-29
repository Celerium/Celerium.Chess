function Get-ChessPlayerGames {
<#
    .SYNOPSIS
        Player Games

    .DESCRIPTION
        The Get-ChessPlayerGames cmdlet invokes the GET method of the /pub/player/{Username}/games endpoint (Player Games)

        Get the Daily Chess games that a player is currently playing.

    .PARAMETER Username
        The Chess.com username of the player
        The username is not case sensitive, it is sent to Chess.com in lower case

    .EXAMPLE
        Get-ChessPlayerGames -Username 'erik'

        Returns the result of the /pub/player/{Username}/games endpoint

    .EXAMPLE
        'erik' | Get-ChessPlayerGames

        Sends each value from the pipeline to the /pub/player/{Username}/games endpoint

    .NOTES
        Endpoint : GET /pub/player/{Username}/games

    .LINK
        https://celerium.github.io/Celerium.Chess/site/Player/Get-ChessPlayerGames.html

    .LINK
        https://www.chess.com/news/view/published-data-api#pubapi-endpoint-games-current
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

        $ResourceUri = "/pub/player/$([System.Uri]::EscapeDataString($Username.ToLowerInvariant()))/games"

        $InvokeParams = @{
            Method      = 'GET'
            ResourceUri = $ResourceUri
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-ChessRequest @InvokeParams

    }

    end {}

}
