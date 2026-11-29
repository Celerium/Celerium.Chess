function Get-ChessPlayerTournaments {
<#
    .SYNOPSIS
        Player Tournaments

    .DESCRIPTION
        The Get-ChessPlayerTournaments cmdlet invokes the GET method of the /pub/player/{Username}/tournaments endpoint (Player Tournaments)

        Get the tournaments a player is registered for, is attending, or has attended in the past.

    .PARAMETER Username
        The Chess.com username of the player
        The username is not case sensitive, it is sent to Chess.com in lower case

    .EXAMPLE
        Get-ChessPlayerTournaments -Username 'erik'

        Returns the result of the /pub/player/{Username}/tournaments endpoint

    .EXAMPLE
        'erik' | Get-ChessPlayerTournaments

        Sends each value from the pipeline to the /pub/player/{Username}/tournaments endpoint

    .NOTES
        Endpoint : GET /pub/player/{Username}/tournaments

    .LINK
        https://celerium.github.io/Celerium.Chess/site/Player/Get-ChessPlayerTournaments.html

    .LINK
        https://www.chess.com/news/view/published-data-api#pubapi-endpoint-player-tournaments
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

        $ResourceUri = "/pub/player/$([System.Uri]::EscapeDataString($Username.ToLowerInvariant()))/tournaments"

        $InvokeParams = @{
            Method      = 'GET'
            ResourceUri = $ResourceUri
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-ChessRequest @InvokeParams

    }

    end {}

}
