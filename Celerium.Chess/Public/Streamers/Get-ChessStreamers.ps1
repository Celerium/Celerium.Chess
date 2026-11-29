function Get-ChessStreamers {
<#
    .SYNOPSIS
        Streamers

    .DESCRIPTION
        The Get-ChessStreamers cmdlet invokes the GET method of the /pub/streamers endpoint (Streamers)

        Get information about the Chess.com streamers.

    .EXAMPLE
        Get-ChessStreamers

        Returns the result of the /pub/streamers endpoint

    .NOTES
        Endpoint : GET /pub/streamers

    .LINK
        https://celerium.github.io/Celerium.Chess/site/Streamers/Get-ChessStreamers.html

    .LINK
        https://www.chess.com/news/view/published-data-api#pubapi-streamers
#>

    [CmdletBinding()]
    param ()

    begin {

        $FunctionName   = $MyInvocation.InvocationName
        $ParameterName  = $FunctionName + '_Parameters' -replace '-', '_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        $ResourceUri = "/pub/streamers"

        $InvokeParams = @{
            Method      = 'GET'
            ResourceUri = $ResourceUri
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-ChessRequest @InvokeParams

    }

    end {}

}
