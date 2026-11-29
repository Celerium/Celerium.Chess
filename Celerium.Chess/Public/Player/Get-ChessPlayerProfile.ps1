function Get-ChessPlayerProfile {
<#
    .SYNOPSIS
        Player Profile

    .DESCRIPTION
        The Get-ChessPlayerProfile cmdlet invokes the GET method of the /pub/player/{Username} endpoint (Player Profile)

        Get additional details about a player.

    .PARAMETER Username
        The Chess.com username of the player
        The username is not case sensitive, it is sent to Chess.com in lower case

    .EXAMPLE
        Get-ChessPlayerProfile -Username 'erik'

        Returns the result of the /pub/player/{Username} endpoint

    .EXAMPLE
        'erik' | Get-ChessPlayerProfile

        Sends each value from the pipeline to the /pub/player/{Username} endpoint

    .NOTES
        Endpoint : GET /pub/player/{Username}

    .LINK
        https://celerium.github.io/Celerium.Chess/site/Player/Get-ChessPlayerProfile.html

    .LINK
        https://www.chess.com/news/view/published-data-api#pubapi-endpoint-player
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

        $ResourceUri = "/pub/player/$([System.Uri]::EscapeDataString($Username.ToLowerInvariant()))"

        $InvokeParams = @{
            Method      = 'GET'
            ResourceUri = $ResourceUri
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-ChessRequest @InvokeParams

    }

    end {}

}
