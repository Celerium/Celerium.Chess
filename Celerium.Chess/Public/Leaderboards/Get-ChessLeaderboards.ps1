function Get-ChessLeaderboards {
<#
    .SYNOPSIS
        Leaderboards

    .DESCRIPTION
        The Get-ChessLeaderboards cmdlet invokes the GET method of the /pub/leaderboards endpoint (Leaderboards)

        Get the top 50 players of daily games, live games, tactics, and lessons.

    .EXAMPLE
        Get-ChessLeaderboards

        Returns the result of the /pub/leaderboards endpoint

    .NOTES
        Endpoint : GET /pub/leaderboards

    .LINK
        https://celerium.github.io/Celerium.Chess/site/Leaderboards/Get-ChessLeaderboards.html

    .LINK
        https://www.chess.com/news/view/published-data-api#pubapi-leaderboards
#>

    [CmdletBinding()]
    param ()

    begin {

        $FunctionName   = $MyInvocation.InvocationName
        $ParameterName  = $FunctionName + '_Parameters' -replace '-', '_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        $ResourceUri = "/pub/leaderboards"

        $InvokeParams = @{
            Method      = 'GET'
            ResourceUri = $ResourceUri
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-ChessRequest @InvokeParams

    }

    end {}

}
