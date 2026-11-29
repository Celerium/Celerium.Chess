<#
.SYNOPSIS
    Shows an overview of a Chess.com club using the Celerium.Chess module

.DESCRIPTION
    The Invoke-ClubOverviewExample script gathers the public profile of one club
    and counts its members by activity level

    The Chess.com API is read-only, nothing is created, changed, or deleted

.PARAMETER ClubId
    The url ID of the club, this is the last part of the club url

    Example: pro-chess-league-late-qualifier

.PARAMETER Top
    Defines how many of the most recently joined members to show

.PARAMETER Contact
    Contact information (such as an email address) that is added to the user agent

    Chess.com recommends using a user agent that contains contact information

.EXAMPLE
    .\Invoke-ClubOverviewExample.ps1 -ClubId 'pro-chess-league-late-qualifier'

    Shows an overview of the club

.EXAMPLE
    .\Invoke-ClubOverviewExample.ps1 -ClubId 'pro-chess-league-late-qualifier' -Top 5 -Verbose

    Shows an overview of the club with the 5 most recently joined members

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
    [string]$ClubId,

    [Parameter(Mandatory = $false)]
    [ValidateRange(1, 100)]
    [int]$Top = 10,

    [Parameter(Mandatory = $false)]
    [string]$Contact
)

if (-not (Get-Module -Name Celerium.Chess)) { Import-Module -Name Celerium.Chess -ErrorAction Stop }

if ($Contact) { Add-ChessUserAgent -Contact $Contact }

Write-Verbose "Getting the profile of [ $ClubId ]"
$ClubProfile = Get-ChessClubProfile -ClubId $ClubId

Write-Verbose "Getting the members of [ $ClubId ]"
$Members = Get-ChessClubMembers -ClubId $ClubId

[PSCustomObject]@{
    Name            = $ClubProfile.name
    Country         = ($ClubProfile.country -split '/')[-1]
    Visibility      = $ClubProfile.visibility
    Created         = [System.DateTimeOffset]::FromUnixTimeSeconds([int64]$ClubProfile.created).UtcDateTime
    MembersCount    = $ClubProfile.members_count
    WeeklyMembers   = @($Members.weekly).Count
    MonthlyMembers  = @($Members.monthly).Count
    AllTimeMembers  = @($Members.all_time).Count
}

$Recent = @($Members.weekly) + @($Members.monthly) + @($Members.all_time) |
            Where-Object { $_ } |
                Sort-Object -Property joined -Descending |
                    Select-Object -First $Top

$Recent | ForEach-Object {
    [PSCustomObject]@{
        Username    = $_.username
        Joined      = [System.DateTimeOffset]::FromUnixTimeSeconds([int64]$_.joined).UtcDateTime
    }
} | Format-Table -AutoSize
