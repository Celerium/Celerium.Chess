function Get-ChessPlayerGameArchivePgn {
<#
    .SYNOPSIS
        Player Game Archive PGN

    .DESCRIPTION
        The Get-ChessPlayerGameArchivePgn cmdlet invokes the GET method of the /pub/player/{Username}/games/{Year}/{Month}/pgn endpoint (Player Game Archive PGN)

        Get all of the games a player finished in a month in the standard multi-game PGN format
        The result is text instead of an object

    .PARAMETER Username
        The Chess.com username of the player
        The username is not case sensitive, it is sent to Chess.com in lower case

    .PARAMETER Year
        The 4 digit year of the archive

    .PARAMETER Month
        The month of the archive
        The month is sent to Chess.com with 2 digits

    .EXAMPLE
        Get-ChessPlayerGameArchivePgn -Username 'erik' -Year 2014 -Month 1

        Returns the result of the /pub/player/{Username}/games/{Year}/{Month}/pgn endpoint

    .EXAMPLE
        'erik' | Get-ChessPlayerGameArchivePgn -Year 2014 -Month 1

        Sends each value from the pipeline to the /pub/player/{Username}/games/{Year}/{Month}/pgn endpoint

    .NOTES
        Endpoint : GET /pub/player/{Username}/games/{Year}/{Month}/pgn

    .LINK
        https://celerium.github.io/Celerium.Chess/site/Player/Get-ChessPlayerGameArchivePgn.html

    .LINK
        https://www.chess.com/news/view/published-data-api#pubapi-endpoint-games-pgn
#>

    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true)]
        [ValidatePattern('^[A-Za-z0-9_-]+$')]
        [string]$Username,

        [Parameter(Mandatory = $true, Position = 1, ValueFromPipelineByPropertyName = $true)]
        [ValidateRange(1000, 9999)]
        [int]$Year,

        [Parameter(Mandatory = $true, Position = 2, ValueFromPipelineByPropertyName = $true)]
        [ValidateRange(1, 12)]
        [int]$Month
    )

    begin {

        $FunctionName   = $MyInvocation.InvocationName
        $ParameterName  = $FunctionName + '_Parameters' -replace '-', '_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        $ResourceUri = "/pub/player/$([System.Uri]::EscapeDataString($Username.ToLowerInvariant()))/games/$Year/$('{0:D2}' -f $Month)/pgn"

        $InvokeParams = @{
            Method      = 'GET'
            ResourceUri = $ResourceUri
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-ChessRequest @InvokeParams

    }

    end {}

}
