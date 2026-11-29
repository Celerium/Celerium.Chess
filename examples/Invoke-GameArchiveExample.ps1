<#
.SYNOPSIS
    Returns the games a Chess.com player finished in a month using the Celerium.Chess module

.DESCRIPTION
    The Invoke-GameArchiveExample script finds the games a player finished in one month
    and optionally exports them

    If no year & month are used the latest month the player has an archive for is used

    The Chess.com API is read-only, nothing is created, changed, or deleted on Chess.com

.PARAMETER Username
    The Chess.com username of the player

.PARAMETER Year
    The 4 digit year of the archive

    Must be used together with Month

.PARAMETER Month
    The month of the archive (1-12)

    Must be used together with Year

.PARAMETER OutputPath
    The folder that the games are exported to

    If defined a CSV file with the game summary & a PGN file with the games are created

.PARAMETER Contact
    Contact information (such as an email address) that is added to the user agent

    Chess.com recommends using a user agent that contains contact information

.EXAMPLE
    .\Invoke-GameArchiveExample.ps1 -Username 'erik' -Year 2014 -Month 1

    Returns a summary of the games erik finished in January 2014

.EXAMPLE
    .\Invoke-GameArchiveExample.ps1 -Username 'erik' -OutputPath 'C:\Temp' -Verbose

    Exports the games of the latest archive of erik to C:\Temp

.NOTES
    N/A

.INPUTS
    N/A

.OUTPUTS
    Console

.LINK
    https://github.com/Celerium/Celerium.Chess
#>

<############################################################################################
                                        Code
############################################################################################>
#Requires -Version 5.1
<# #Requires -Modules @{ ModuleName='Celerium.Chess'; ModuleVersion='1.1.0' } #>

[CmdletBinding()]
param (
    [Parameter(Mandatory = $true)]
    [ValidateNotNullOrEmpty()]
    [string]$Username,

    [Parameter(Mandatory = $false)]
    [ValidateRange(1000, 9999)]
    [int]$Year,

    [Parameter(Mandatory = $false)]
    [ValidateRange(1, 12)]
    [int]$Month,

    [Parameter(Mandatory = $false)]
    [string]$OutputPath,

    [Parameter(Mandatory = $false)]
    [string]$Contact
)

if (-not (Get-Module -Name Celerium.Chess)) { Import-Module -Name Celerium.Chess -ErrorAction Stop }

if ($PSBoundParameters.ContainsKey('Year') -ne $PSBoundParameters.ContainsKey('Month')) { throw 'The Year & Month parameters must be used together' }

if ($Contact) { Add-ChessUserAgent -Contact $Contact }

if (-not $PSBoundParameters.ContainsKey('Year')) {

    Write-Verbose "Getting the archives of [ $Username ]"
    $Archives = @((Get-ChessPlayerGameArchives -Username $Username).archives)
    if ($Archives.Count -eq 0) { throw "[ $Username ] does not have any archives" }

    # The archive urls end with /YYYY/MM
    $Latest = $Archives[-1] -split '/'
    $Year   = [int]$Latest[-2]
    $Month  = [int]$Latest[-1]

}

Write-Verbose "Getting the games of [ $Username ] for [ $Year-$('{0:D2}' -f $Month) ]"
$Games = @((Get-ChessPlayerGameMonthlyArchive -Username $Username -Year $Year -Month $Month).games)

$Summary = foreach ($Game in $Games) {
    [PSCustomObject]@{
        EndTime     = [System.DateTimeOffset]::FromUnixTimeSeconds([int64]$Game.end_time).UtcDateTime
        TimeClass   = $Game.time_class
        Rules       = $Game.rules
        White       = $Game.white.username
        WhiteResult = $Game.white.result
        Black       = $Game.black.username
        BlackResult = $Game.black.result
        Url         = $Game.url
    }
}

if ($OutputPath) {

    if (-not (Test-Path -Path $OutputPath -PathType Container)) { New-Item -Path $OutputPath -ItemType Directory > $null }

    $FileName = "$Username-$Year-$('{0:D2}' -f $Month)"

    $Summary | Export-Csv -Path (Join-Path -Path $OutputPath -ChildPath "$FileName.csv") -NoTypeInformation

    Write-Verbose "Getting the PGN of [ $Username ] for [ $Year-$('{0:D2}' -f $Month) ]"
    Get-ChessPlayerGameArchivePgn -Username $Username -Year $Year -Month $Month | Set-Content -Path (Join-Path -Path $OutputPath -ChildPath "$FileName.pgn") -Encoding UTF8

}

$Summary
