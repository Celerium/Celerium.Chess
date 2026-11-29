function Get-ChessPlayerGamesToMove {
<#
    .SYNOPSIS
        Player Games to Move

    .DESCRIPTION
        The Get-ChessPlayerGamesToMove cmdlet invokes the GET method of the /pub/player/{Username}/games/to-move endpoint (Player Games to Move)

        Get the Daily Chess games where it is the player's turn to act.

    .PARAMETER Username
        The Chess.com username of the player
        The username is not case sensitive, it is sent to Chess.com in lower case

    .EXAMPLE
        Get-ChessPlayerGamesToMove -Username 'erik'

        Returns the result of the /pub/player/{Username}/games/to-move endpoint

    .EXAMPLE
        'erik' | Get-ChessPlayerGamesToMove

        Sends each value from the pipeline to the /pub/player/{Username}/games/to-move endpoint

    .NOTES
        Endpoint : GET /pub/player/{Username}/games/to-move

    .LINK
        https://celerium.github.io/Celerium.Chess/site/Player/Get-ChessPlayerGamesToMove.html

    .LINK
        https://www.chess.com/news/view/published-data-api#pubapi-endpoint-games-tomove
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

        $ResourceUri = "/pub/player/$([System.Uri]::EscapeDataString($Username.ToLowerInvariant()))/games/to-move"

        $InvokeParams = @{
            Method      = 'GET'
            ResourceUri = $ResourceUri
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-ChessRequest @InvokeParams

    }

    end {}

}
