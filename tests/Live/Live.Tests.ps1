<#
.NOTES
    Copyright 1990-2027 Celerium

    NAME: Live.Tests.ps1
    Type: PowerShell

.SYNOPSIS
    Live Pester tests that send real read-only requests to the Chess.com API

.DESCRIPTION
    The live tests send real GET requests to https://api.chess.com. The Chess.com published data API
    does not require authentication and is read-only so nothing can be changed by these tests

    The tests use the following environment variables:
        CHESS_USERNAME  - Required, the Chess.com username used by the player tests
                          Every test is skipped when it is not set
        CHESS_BASE_URI  - Optional, defaults to https://api.chess.com
        CHESS_CONTACT   - Optional, contact information that is added to the user agent

    Chess.com rate limits parallel requests, so the requests are sent one after the other with a short
    pause between them. At most 15 requests are sent. Requests that need a value from an earlier response
    (such as a club of the player) are skipped when the earlier response does not have that value

    The tests are tagged 'Live' and are skipped by build\Invoke-PesterTests.ps1 unless the tag is included

.PARAMETER ModuleName
    The name of the local module to import

.PARAMETER Version
    The version of the local module to import

.PARAMETER BuildTarget
    Which version of the module to run tests against

    Allowed values:
        'built', 'notBuilt'

.EXAMPLE
    $env:CHESS_USERNAME = '<username>'
    .\build\Invoke-PesterTests.ps1 -Version 1.1.0 -BuildTarget built -IncludeTag Live -ExcludeTag Online

    Runs only the live tests

.LINK
    https://celerium.org

#>

#Requires -Version 5.1
#Requires -Modules @{ ModuleName='Pester'; ModuleVersion='6.0.0' }

[CmdletBinding()]
param (
    [Parameter(Mandatory = $false)]
    [ValidateNotNullOrEmpty()]
    [string]$ModuleName = 'Celerium.Chess',

    [Parameter(Mandatory = $true)]
    [ValidateNotNullOrEmpty()]
    [string]$Version,

    [Parameter(Mandatory = $true)]
    [ValidateSet('built', 'notBuilt')]
    [string]$BuildTarget
)

BeforeDiscovery {
    $PesterTestName = (Get-Item -Path $PSCommandPath).Name
    $NoUsername     = -not $env:CHESS_USERNAME
}

BeforeAll {

    $TestsPath = $PSScriptRoot
    while ($TestsPath -and -not (Test-Path -Path (Join-Path -Path $TestsPath -ChildPath 'TestHelper.ps1'))) { $TestsPath = Split-Path -Path $TestsPath -Parent }
    . (Join-Path -Path $TestsPath -ChildPath 'TestHelper.ps1')

    # The CHESS_* environment variables configure the module during the import
    Import-TestModule -ModuleName $ModuleName -Version $Version -BuildTarget $BuildTarget -KeepEnvironment

    # A recognizable user agent, Chess.com asks every application to identify itself
    $Contact = if ($env:CHESS_CONTACT) { $env:CHESS_CONTACT } else { 'https://github.com/Celerium/Celerium.Chess (automated live tests)' }
    Add-ChessUserAgent -Contact $Contact

    $Username = "$env:CHESS_USERNAME"

    $script:RequestCount = 0

    function Invoke-LiveRequest {
        # Sends one request at a time with a pause in between so that the rate limit is never reached
        param ([scriptblock]$Request)

        if ($script:RequestCount -ge 15) { throw 'The live tests may not send more than 15 requests' }
        $script:RequestCount++

        Start-Sleep -Milliseconds 500
        & $Request
    }

    $script:Lookup = @{}

}

AfterAll {
    Remove-TestModule -ModuleName $ModuleName
}

Describe "Testing the live read-only functions of [ $ModuleName ] with [ $PesterTestName ]" -Tag @('Live') -Skip:$NoUsername {

    Context "Player" {

        It "Gets the profile of the player" {
            $PlayerProfile = Invoke-LiveRequest { Get-ChessPlayerProfile -Username $Username }
            $PlayerProfile.username | Should -Be $Username.ToLowerInvariant()
            $PlayerProfile.player_id | Should -BeGreaterThan 0
            $script:Lookup.Country = "$($PlayerProfile.country)"
        }

        It "Gets the stats of the player" {
            Invoke-LiveRequest { Get-ChessPlayerStats -Username $Username } | Should -Not -BeNullOrEmpty
        }

        It "Gets the current daily games of the player" {
            { Invoke-LiveRequest { Get-ChessPlayerGames -Username $Username } } | Should -Not -Throw
        }

        It "Gets the game archives of the player" {
            $Archives = @((Invoke-LiveRequest { Get-ChessPlayerGameArchives -Username $Username }).archives)
            $script:Lookup.Archive = $Archives | Where-Object { $_ } | Select-Object -Last 1
        }

        It "Gets the games of the newest month" {
            if ($script:Lookup.Archive -notmatch '/games/(\d{4})/(\d{2})$') { Set-ItResult -Skipped -Because 'the player does not have a game archive'; return }
            $script:Lookup.Year     = [int]$Matches[1]
            $script:Lookup.Month    = [int]$Matches[2]

            $Archive = Invoke-LiveRequest { Get-ChessPlayerGameMonthlyArchive -Username $Username -Year $script:Lookup.Year -Month $script:Lookup.Month }
            $Archive.PSObject.Properties.Name | Should -Contain 'games'

            # The archive of the current month can be listed before it contains a finished game
            $Games = @($Archive.games | Where-Object { $_ })
            $script:Lookup.GameCount = $Games.Count
            if ($Games.Count) { $Games[0].url | Should -BeLike 'https://www.chess.com/*' }
        }

        It "Gets the games of the newest month as PGN text" {
            if (-not $script:Lookup.Year) { Set-ItResult -Skipped -Because 'the player does not have a game archive'; return }
            $Pgn = Invoke-LiveRequest { Get-ChessPlayerGameArchivePgn -Username $Username -Year $script:Lookup.Year -Month $script:Lookup.Month }
            , $Pgn | Should -BeOfType [string]
            if ($script:Lookup.GameCount) { $Pgn | Should -BeLike '[[]Event *' }
        }

        It "Gets the clubs of the player" {
            $Clubs = @((Invoke-LiveRequest { Get-ChessPlayerClubs -Username $Username }).clubs)
            $Url = $Clubs | Where-Object { $_.url } | Select-Object -First 1 -ExpandProperty url
            if ($Url -match '/club/([A-Za-z0-9_-]+)$') { $script:Lookup.ClubId = $Matches[1] }
        }

        It "Gets the tournaments of the player" {
            { Invoke-LiveRequest { Get-ChessPlayerTournaments -Username $Username } } | Should -Not -Throw
        }

        It "Throws a 404 error for a player that does not exist" {
            { Invoke-LiveRequest { Get-ChessPlayerProfile -Username 'zz-celerium-no-such-player-zz' } } | Should -Throw '*404*'
        }

    }

    Context "Club & country of the player" {

        It "Gets the profile of a club of the player" {
            if (-not $script:Lookup.ClubId) { Set-ItResult -Skipped -Because 'the player is not a member of a club'; return }
            (Invoke-LiveRequest { Get-ChessClubProfile -ClubId $script:Lookup.ClubId }).name | Should -Not -BeNullOrEmpty
        }

        It "Gets the country of the player" {
            if ($script:Lookup.Country -notmatch '/country/([A-Za-z]{2})$') { Set-ItResult -Skipped -Because 'the profile does not have a country'; return }
            $CountryCode = $Matches[1]
            $Country = Invoke-LiveRequest { Get-ChessCountry -CountryCode $CountryCode }
            $Country.code | Should -Be $CountryCode.ToUpperInvariant()
        }

    }

    Context "Puzzles & leaderboards" {

        It "Gets the daily puzzle" {
            (Invoke-LiveRequest { Get-ChessDailyPuzzle }).fen | Should -Not -BeNullOrEmpty
        }

        It "Gets the leaderboards" {
            (Invoke-LiveRequest { Get-ChessLeaderboards }).daily | Should -Not -BeNullOrEmpty
        }

        It "Sent at most 15 requests" {
            $script:RequestCount | Should -BeLessOrEqual 15
        }

    }

}
