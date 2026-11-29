function Get-ChessPointSystemConfig {
<#
    .SYNOPSIS
        Point System Config

    .DESCRIPTION
        The Get-ChessPointSystemConfig cmdlet invokes the GET method of the /pub/point-system-config endpoint (Point System Config)

        Get the point system configuration that is published by Chess.com.

    .EXAMPLE
        Get-ChessPointSystemConfig

        Returns the result of the /pub/point-system-config endpoint

    .NOTES
        Endpoint : GET /pub/point-system-config

    .LINK
        https://celerium.github.io/Celerium.Chess/site/PointSystemConfig/Get-ChessPointSystemConfig.html

    .LINK
        https://www.chess.com/news/view/published-data-api
#>

    [CmdletBinding()]
    param ()

    begin {

        $FunctionName   = $MyInvocation.InvocationName
        $ParameterName  = $FunctionName + '_Parameters' -replace '-', '_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        $ResourceUri = "/pub/point-system-config"

        $InvokeParams = @{
            Method      = 'GET'
            ResourceUri = $ResourceUri
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-ChessRequest @InvokeParams

    }

    end {}

}
