function Get-ChessPlayerClubs {
<#
    .SYNOPSIS
        Player Clubs

    .DESCRIPTION
        The Get-ChessPlayerClubs cmdlet invokes the GET method of the /pub/player/{Username}/clubs endpoint (Player Clubs)

        Get the clubs a player is a member of, with the joined date and the last activity date.

    .PARAMETER Username
        The Chess.com username of the player
        The username is not case sensitive, it is sent to Chess.com in lower case

    .EXAMPLE
        Get-ChessPlayerClubs -Username 'erik'

        Returns the result of the /pub/player/{Username}/clubs endpoint

    .EXAMPLE
        'erik' | Get-ChessPlayerClubs

        Sends each value from the pipeline to the /pub/player/{Username}/clubs endpoint

    .NOTES
        Endpoint : GET /pub/player/{Username}/clubs

    .LINK
        https://celerium.github.io/Celerium.Chess/site/Player/Get-ChessPlayerClubs.html

    .LINK
        https://www.chess.com/news/view/published-data-api#pubapi-endpoint-player-clubs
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

        $ResourceUri = "/pub/player/$([System.Uri]::EscapeDataString($Username.ToLowerInvariant()))/clubs"

        $InvokeParams = @{
            Method      = 'GET'
            ResourceUri = $ResourceUri
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-ChessRequest @InvokeParams

    }

    end {}

}
