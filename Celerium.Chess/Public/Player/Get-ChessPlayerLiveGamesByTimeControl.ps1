function Get-ChessPlayerLiveGamesByTimeControl {
<#
    .SYNOPSIS
        Player Live Games by Time Control

    .DESCRIPTION
        The Get-ChessPlayerLiveGamesByTimeControl cmdlet invokes the GET method of the /pub/player/{Username}/games/live/{BaseTime}/{Increment} endpoint (Player Live Games by Time Control)

        Get the Live Chess games that a player has finished for a time control.

    .PARAMETER Username
        The Chess.com username of the player
        The username is not case sensitive, it is sent to Chess.com in lower case

    .PARAMETER BaseTime
        The base time of the time control in seconds

    .PARAMETER Increment
        The increment of the time control in seconds
        The default value is 0

    .EXAMPLE
        Get-ChessPlayerLiveGamesByTimeControl -Username 'erik' -BaseTime 600

        Returns the result of the /pub/player/{Username}/games/live/{BaseTime}/{Increment} endpoint

    .EXAMPLE
        'erik' | Get-ChessPlayerLiveGamesByTimeControl -BaseTime 600

        Sends each value from the pipeline to the /pub/player/{Username}/games/live/{BaseTime}/{Increment} endpoint

    .NOTES
        Endpoint : GET /pub/player/{Username}/games/live/{BaseTime}/{Increment}

    .LINK
        https://celerium.github.io/Celerium.Chess/site/Player/Get-ChessPlayerLiveGamesByTimeControl.html

    .LINK
        https://www.chess.com/news/view/published-data-api#pubapi-endpoint-games-live
#>

    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true)]
        [ValidatePattern('^[A-Za-z0-9_-]+$')]
        [string]$Username,

        [Parameter(Mandatory = $true, Position = 1, ValueFromPipelineByPropertyName = $true)]
        [ValidateRange(1, [int]::MaxValue)]
        [int]$BaseTime,

        [Parameter(Mandatory = $false, Position = 2, ValueFromPipelineByPropertyName = $true)]
        [ValidateRange(0, [int]::MaxValue)]
        [int]$Increment = 0
    )

    begin {

        $FunctionName   = $MyInvocation.InvocationName
        $ParameterName  = $FunctionName + '_Parameters' -replace '-', '_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        $ResourceUri = "/pub/player/$([System.Uri]::EscapeDataString($Username.ToLowerInvariant()))/games/live/$BaseTime/$Increment"

        $InvokeParams = @{
            Method      = 'GET'
            ResourceUri = $ResourceUri
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-ChessRequest @InvokeParams

    }

    end {}

}
