function Get-ChessTitledPlayers {
<#
    .SYNOPSIS
        Titled Players

    .DESCRIPTION
        The Get-ChessTitledPlayers cmdlet invokes the GET method of the /pub/titled/{Title} endpoint (Titled Players)

        Get the usernames of all the players with a chess title.

    .PARAMETER Title
        The title abbreviation of the players to list
        Allowed values: GM, WGM, IM, WIM, FM, WFM, NM, WNM, CM, WCM

    .EXAMPLE
        Get-ChessTitledPlayers -Title 'GM'

        Returns the result of the /pub/titled/{Title} endpoint

    .EXAMPLE
        'GM' | Get-ChessTitledPlayers

        Sends each value from the pipeline to the /pub/titled/{Title} endpoint

    .NOTES
        Endpoint : GET /pub/titled/{Title}

    .LINK
        https://celerium.github.io/Celerium.Chess/site/Player/Get-ChessTitledPlayers.html

    .LINK
        https://www.chess.com/news/view/published-data-api#pubapi-endpoint-titled
#>

    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true)]
        [ValidateSet('GM', 'WGM', 'IM', 'WIM', 'FM', 'WFM', 'NM', 'WNM', 'CM', 'WCM')]
        [string]$Title
    )

    begin {

        $FunctionName   = $MyInvocation.InvocationName
        $ParameterName  = $FunctionName + '_Parameters' -replace '-', '_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        $ResourceUri = "/pub/titled/$([System.Uri]::EscapeDataString($Title.ToUpperInvariant()))"

        $InvokeParams = @{
            Method      = 'GET'
            ResourceUri = $ResourceUri
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-ChessRequest @InvokeParams

    }

    end {}

}
