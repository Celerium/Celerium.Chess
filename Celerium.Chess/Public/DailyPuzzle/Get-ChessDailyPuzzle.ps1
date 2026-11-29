function Get-ChessDailyPuzzle {
<#
    .SYNOPSIS
        Daily Puzzle

    .DESCRIPTION
        The Get-ChessDailyPuzzle cmdlet invokes the GET method of the /pub/puzzle endpoint (Daily Puzzle)

        Get information about the daily puzzle of Chess.com.

    .EXAMPLE
        Get-ChessDailyPuzzle

        Returns the result of the /pub/puzzle endpoint

    .NOTES
        Endpoint : GET /pub/puzzle

    .LINK
        https://celerium.github.io/Celerium.Chess/site/DailyPuzzle/Get-ChessDailyPuzzle.html

    .LINK
        https://www.chess.com/news/view/published-data-api#pubapi-daily-puzzle
#>

    [CmdletBinding()]
    param ()

    begin {

        $FunctionName   = $MyInvocation.InvocationName
        $ParameterName  = $FunctionName + '_Parameters' -replace '-', '_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        $ResourceUri = "/pub/puzzle"

        $InvokeParams = @{
            Method      = 'GET'
            ResourceUri = $ResourceUri
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-ChessRequest @InvokeParams

    }

    end {}

}
