function Get-ChessPlayerGameArchives {
<#
    .SYNOPSIS
        Player Game Archives

    .DESCRIPTION
        The Get-ChessPlayerGameArchives cmdlet invokes the GET method of the /pub/player/{Username}/games/archives endpoint (Player Game Archives)

        Get the list of monthly archives that are available for a player.

    .PARAMETER Username
        The Chess.com username of the player
        The username is not case sensitive, it is sent to Chess.com in lower case

    .EXAMPLE
        Get-ChessPlayerGameArchives -Username 'erik'

        Returns the result of the /pub/player/{Username}/games/archives endpoint

    .EXAMPLE
        'erik' | Get-ChessPlayerGameArchives

        Sends each value from the pipeline to the /pub/player/{Username}/games/archives endpoint

    .NOTES
        Endpoint : GET /pub/player/{Username}/games/archives

    .LINK
        https://celerium.github.io/Celerium.Chess/site/Player/Get-ChessPlayerGameArchives.html

    .LINK
        https://www.chess.com/news/view/published-data-api#pubapi-endpoint-games-archive-list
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

        $ResourceUri = "/pub/player/$([System.Uri]::EscapeDataString($Username.ToLowerInvariant()))/games/archives"

        $InvokeParams = @{
            Method      = 'GET'
            ResourceUri = $ResourceUri
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-ChessRequest @InvokeParams

    }

    end {}

}
