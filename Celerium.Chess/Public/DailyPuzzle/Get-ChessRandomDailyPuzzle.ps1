function Get-ChessRandomDailyPuzzle {
<#
    .SYNOPSIS
        Random Daily Puzzle

    .DESCRIPTION
        The Get-ChessRandomDailyPuzzle cmdlet invokes the GET method of the /pub/puzzle/random endpoint (Random Daily Puzzle)

        Get information about a randomly picked daily puzzle.

    .EXAMPLE
        Get-ChessRandomDailyPuzzle

        Returns the result of the /pub/puzzle/random endpoint

    .NOTES
        Endpoint : GET /pub/puzzle/random

    .LINK
        https://celerium.github.io/Celerium.Chess/site/DailyPuzzle/Get-ChessRandomDailyPuzzle.html

    .LINK
        https://www.chess.com/news/view/published-data-api#pubapi-random-daily-puzzle
#>

    [CmdletBinding()]
    param ()

    begin {

        $FunctionName   = $MyInvocation.InvocationName
        $ParameterName  = $FunctionName + '_Parameters' -replace '-', '_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        $ResourceUri = "/pub/puzzle/random"

        $InvokeParams = @{
            Method      = 'GET'
            ResourceUri = $ResourceUri
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-ChessRequest @InvokeParams

    }

    end {}

}
