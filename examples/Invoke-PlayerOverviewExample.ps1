<#
.SYNOPSIS
    Shows an overview of a Chess.com player using the Celerium.Chess module

.DESCRIPTION
    The Invoke-PlayerOverviewExample script gathers the public profile, the ratings,
    the clubs, & the country of one player

    The Chess.com API is read-only, nothing is created, changed, or deleted

    The requests are sent one after the other because Chess.com rate limits parallel requests

.PARAMETER Username
    The Chess.com username of the player

.PARAMETER Contact
    Contact information (such as an email address) that is added to the user agent

    Chess.com recommends using a user agent that contains contact information

.EXAMPLE
    .\Invoke-PlayerOverviewExample.ps1 -Username 'erik'

    Shows an overview of the player erik

.EXAMPLE
    .\Invoke-PlayerOverviewExample.ps1 -Username 'erik' -Contact 'me@example.com' -Verbose

    Shows an overview of the player erik & shows progress information while the script runs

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
    [string]$Contact
)

if (-not (Get-Module -Name Celerium.Chess)) { Import-Module -Name Celerium.Chess -ErrorAction Stop }

if ($Contact) { Add-ChessUserAgent -Contact $Contact }

Write-Verbose "Getting the profile of [ $Username ]"
$PlayerProfile = Get-ChessPlayerProfile -Username $Username

Write-Verbose "Getting the stats of [ $Username ]"
$Stats = Get-ChessPlayerStats -Username $Username

Write-Verbose "Getting the clubs of [ $Username ]"
$Clubs = Get-ChessPlayerClubs -Username $Username

# The country is the last part of the country url
$CountryCode    = ($PlayerProfile.country -split '/')[-1]
$Country        = if ($CountryCode) { Get-ChessCountry -CountryCode $CountryCode }

[PSCustomObject]@{
    Username    = $PlayerProfile.username
    Name        = $PlayerProfile.name
    Title       = $PlayerProfile.title
    Status      = $PlayerProfile.status
    Country     = $Country.name
    Followers   = $PlayerProfile.followers
    Joined      = [System.DateTimeOffset]::FromUnixTimeSeconds([int64]$PlayerProfile.joined).UtcDateTime
    LastOnline  = [System.DateTimeOffset]::FromUnixTimeSeconds([int64]$PlayerProfile.last_online).UtcDateTime
    Clubs       = @($Clubs.clubs).Count
}

$Ratings = foreach ($Property in $Stats.PSObject.Properties) {

    # Only the game types have a record, tactics & puzzle rush do not
    if ($Property.Name -like 'chess*_*' -and $Property.Value.last) {
        [PSCustomObject]@{
            GameType    = $Property.Name
            Rating      = $Property.Value.last.rating
            Wins        = $Property.Value.record.win
            Losses      = $Property.Value.record.loss
            Draws       = $Property.Value.record.draw
        }
    }

}

$Ratings | Sort-Object -Property Rating -Descending | Format-Table -AutoSize
