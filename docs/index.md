---
Module Name: Celerium.Chess
online version: https://github.com/Celerium/Celerium.Chess
title: Home
has_children: true
layout: default
nav_order: 1
---

<h1 align="center">
  <br>
  <a href="https://www.chess.com"><img src="https://raw.githubusercontent.com/Celerium/Celerium.Chess/refs/heads/main/.github/images/PoSHGallery_Celerium.Chess.png" alt="Celerium.Chess" width="200"></a>
  <br>
  Celerium.Chess
  <br>
</h1>

[![CI][CI-shield]][CI-url]
[![GitHub_Pages][GitHub_Pages-shield]][GitHub_Pages-url]

[![PoshGallery_Version][PoshGallery_Version-shield]][PoshGallery_Version-url]
[![PoshGallery_Platforms][PoshGallery_Platforms-shield]][PoshGallery_Platforms-url]
[![PoshGallery_Downloads][PoshGallery_Downloads-shield]][PoshGallery_Downloads-url]
[![codeSize][codeSize-shield]][codeSize-url]

[![Contributors][contributors-shield]][contributors-url]
[![Forks][forks-shield]][forks-url]
[![Stargazers][stars-shield]][stars-url]
[![Issues][issues-shield]][issues-url]

[![GitHub_License][GitHub_License-shield]][GitHub_License-url]

<a name="readme-top"></a>

<!-- PROJECT LOGO -->
<br />
<div align="center">
  <a href="https://www.chess.com">
    <img src="https://raw.githubusercontent.com/Celerium/Celerium.Chess/refs/heads/main/.github/images/PoSHGitHub_Celerium.Chess.png" alt="Logo">
  </a>

  <p align="center">
    <a href="https://www.powershellgallery.com/packages/Celerium.Chess" target="_blank">PowerShell Gallery</a>
    ·
    <a href="https://github.com/Celerium/Celerium.Chess/issues/new/choose" target="_blank">Report Bug</a>
    ·
    <a href="https://github.com/Celerium/Celerium.Chess/issues/new/choose" target="_blank">Request Feature</a>
  </p>
</div>

---

## About The Project

The [Celerium.Chess](https://www.powershellgallery.com/packages/Celerium.Chess) PowerShell wrapper offers a way to read the public data of the [Chess.com published data API](https://www.chess.com/news/view/published-data-api) (PubAPI). This module serves to abstract away the details of interacting with the API's endpoints in such a way that is consistent with PowerShell nomenclature. This gives chess players and PowerShell developers a convenient and familiar way of using the API to create reports, automation, and integrations.

- :book: **Celerium.Chess** project documentation can be found on [Github Pages](https://celerium.github.io/Celerium.Chess/)
- :book: Chess.com's API documentation is hosted at [Published-Data API](https://www.chess.com/news/view/published-data-api) & [What is the PubAPI and how do I use it?](https://support.chess.com/en/articles/9650547-what-is-the-pubapi-and-how-do-i-use-it)

A function is generated for every request of the Chess.com Postman collection ([Chess-Postman.json](https://github.com/Celerium/Celerium.Chess/blob/main/docs/Chess-Postman.json)) and for the endpoints that are documented by Chess.com but are not part of the collection. Every endpoint is tracked in the [endpoints.csv](https://github.com/Celerium/Celerium.Chess/blob/main/docs/endpoints.csv) file.

:information_source: This module is not affiliated with or endorsed by Chess.com.

In order to maintain PowerShell best practices, only approved verbs are used and PowerShell's `verb-noun` nomenclature is respected. Each noun is prefixed with `Chess` in an attempt to prevent naming problems. All commands, parameters, & variables use PascalCase.

- GET -> `Get-Chess*`
- POST -> `New-Chess*`
- PUT\PATCH -> `Set-Chess*`
- DELETE -> `Remove-Chess*`

The PubAPI is **read-only**, so every public function is a `Get-Chess*` function and no function can change data. The `New-`, `Set-`, & `Remove-` functions are only created if Chess.com ever adds a write endpoint. They would support `-WhatIf` & ask for confirmation.

For example, one might access the `/pub/player/erik` endpoint by running the following PowerShell command:

```posh
Get-ChessPlayerProfile -Username erik
```

- Function names are built from the name of the request in the Chess.com Postman collection, such as the `Player Profile` request is `Get-ChessPlayerProfile`
- Path parameters are parameters of the function, such as `-Username`, `-Year`, & `-Month`. Usernames are sent in lower case & country codes in upper case so the case you use does not matter
- Path parameters that are strings accept values from the pipeline, `'erik', 'hikaru' | Get-ChessPlayerProfile`
- The response of the API is returned as is, as an object. Endpoints that return PGN text (`Get-ChessPlayerGameArchivePgn`) return a string
- Every function (public & private) is exposed when the module is imported

<p align="right">(<a href="#readme-top">back to top</a>)</p>

## Install

This module can be installed directly from the [PowerShell Gallery](https://www.powershellgallery.com/packages/Celerium.Chess) with the following command:

```posh
Install-Module -Name Celerium.Chess
```

- :information_source: This module supports Windows PowerShell 5.1 and PowerShell 7+ on Windows, Linux, & macOS. Every change is tested on all of them by the [CI workflow](https://github.com/Celerium/Celerium.Chess/blob/main/.github/workflows/ci.yml).
- :information_source: If you are running an older version of PowerShell, or if PowerShellGet is unavailable, you can manually download the *main* branch and place the latest version of *Celerium.Chess* from the build folder into the *(default)* `C:\Program Files\WindowsPowerShell\Modules` folder.

**Celerium.Chess** project documentation can be found on [Github Pages](https://celerium.github.io/Celerium.Chess/)

- A full list of functions can be retrieved by running `Get-Command -Module Celerium.Chess`.
- Help info and a list of parameters can be found by running `Get-Help <command name>`, such as:

```posh
Get-Help Get-ChessPlayerProfile
Get-Help Get-ChessPlayerProfile -Full
```

- Use wildcards to find the function for an endpoint:

```posh
Get-Command -Module Celerium.Chess -Name Get-Chess*Archive*
```

<p align="right">(<a href="#readme-top">back to top</a>)</p>

## Initial Setup

The Chess.com API does not require authentication, so the module works as soon as it is imported. The following settings are optional:

1. [**recommended**] Run `Add-ChessUserAgent -Contact 'me@example.com'`
   - Chess.com asks every application to send a recognizable user agent that contains contact information. If suspicious activity is detected Chess.com will try to contact you before your application is blocked.
   <br>

2. [**optional**] Run `Add-ChessBaseUri -BaseUri https://api.chess.com`
   - The default base uri is `https://api.chess.com`, only `https` is supported
   <br>

3. [**optional**] Run `Export-ChessModuleSettings`
   - This will create a config file at `%UserProfile%\Celerium.Chess` (`~/.Celerium.Chess` on Linux & macOS) that holds the *base uri* & *contact* information.
   - Next time you run `Import-Module -Name Celerium.Chess`, this configuration file will automatically be loaded.
   - The config file does not contain any secrets.

**Environment variables** (recommended for CI\CD) are loaded when the module is imported and take precedence over the configuration file:

```posh
$env:CHESS_BASE_URI = 'https://api.chess.com'
$env:CHESS_CONTACT  = 'me@example.com'
Import-Module -Name Celerium.Chess
```

<p align="right">(<a href="#readme-top">back to top</a>)</p>

## Usage

Calling an API endpoint is as simple as running its `Get-Chess*` function.

```posh
# Get the profile & the stats of a player
Get-ChessPlayerProfile -Username erik
(Get-ChessPlayerStats -Username erik).chess_blitz.last.rating

# Get the games a player finished in January 2014
(Get-ChessPlayerGameMonthlyArchive -Username erik -Year 2014 -Month 1).games

# Get the same games as PGN text & save them
Get-ChessPlayerGameArchivePgn -Username erik -Year 2014 -Month 1 | Set-Content -Path .\erik-2014-01.pgn

# Get the usernames of all the grandmasters
(Get-ChessTitledPlayers -Title GM).players

# Get a club & a country
Get-ChessClubProfile -ClubId 'pro-chess-league-late-qualifier'
Get-ChessCountry -CountryCode DE
```

- Chess.com refreshes the data of the endpoints at most every 12 hours.
- Requests are retried when Chess.com answers with `429 Too Many Requests` or a temporary server error. Serial access is unlimited, but parallel requests can be rate limited.
- The full list of endpoints & their functions is tracked in the [endpoints.csv](https://github.com/Celerium/Celerium.Chess/blob/main/docs/endpoints.csv) file and on [Github Pages](https://celerium.github.io/Celerium.Chess/).
- Example scripts can be found in the [examples](https://github.com/Celerium/Celerium.Chess/tree/main/examples) folder of this repository.

### Supported functions

The module has **30** public functions that cover all **22** requests of the Chess.com Postman collection & **8** additional endpoints that are documented by Chess.com (the documented `is-online` endpoint is not included because Chess.com no longer serves it).

|Category         |EndpointUri                                               |Function                               |
|-----------------|----------------------------------------------------------|---------------------------------------|
|Player           |/pub/player/{Username}                                    |Get-ChessPlayerProfile                 |
|Player           |/pub/player/{Username}/stats                              |Get-ChessPlayerStats                   |
|Player           |/pub/player/{Username}/games                              |Get-ChessPlayerGames                   |
|Player           |/pub/player/{Username}/games/to-move                      |Get-ChessPlayerGamesToMove             |
|Player           |/pub/player/{Username}/games/archives                     |Get-ChessPlayerGameArchives            |
|Player           |/pub/player/{Username}/games/{Year}/{Month}               |Get-ChessPlayerGameMonthlyArchive      |
|Player           |/pub/player/{Username}/games/{Year}/{Month}/pgn           |Get-ChessPlayerGameArchivePgn          |
|Player           |/pub/player/{Username}/games/live/{BaseTime}/{Increment}  |Get-ChessPlayerLiveGamesByTimeControl  |
|Player           |/pub/player/{Username}/clubs                              |Get-ChessPlayerClubs                   |
|Player           |/pub/player/{Username}/matches                            |Get-ChessPlayerTeamMatches             |
|Player           |/pub/player/{Username}/tournaments                        |Get-ChessPlayerTournaments             |
|Player           |/pub/titled/{Title}                                       |Get-ChessTitledPlayers                 |
|Club             |/pub/club/{ClubId}                                        |Get-ChessClubProfile                   |
|Club             |/pub/club/{ClubId}/members                                |Get-ChessClubMembers                   |
|Club             |/pub/club/{ClubId}/matches                                |Get-ChessClubTeamMatches               |
|Tournament       |/pub/tournament/{TournamentId}                            |Get-ChessTournamentInformation         |
|Tournament       |/pub/tournament/{TournamentId}/{Round}                    |Get-ChessTournamentRoundInformation    |
|Tournament       |/pub/tournament/{TournamentId}/{Round}/{Group}            |Get-ChessTournamentRoundGroupInformation|
|TeamMatch        |/pub/match/{MatchId}                                      |Get-ChessTeamMatchInformation          |
|TeamMatch        |/pub/match/{MatchId}/{Board}                              |Get-ChessTeamMatchBoardInformation     |
|TeamMatch        |/pub/match/live/{MatchId}                                 |Get-ChessLiveTeamMatchInformation      |
|TeamMatch        |/pub/match/live/{MatchId}/{Board}                         |Get-ChessLiveTeamMatchBoardInformation |
|Country          |/pub/country/{CountryCode}                                |Get-ChessCountry                       |
|Country          |/pub/country/{CountryCode}/players                        |Get-ChessCountryPlayers                |
|Country          |/pub/country/{CountryCode}/clubs                          |Get-ChessCountryClubs                  |
|DailyPuzzle      |/pub/puzzle                                               |Get-ChessDailyPuzzle                   |
|DailyPuzzle      |/pub/puzzle/random                                        |Get-ChessRandomDailyPuzzle             |
|Streamers        |/pub/streamers                                            |Get-ChessStreamers                     |
|Leaderboards     |/pub/leaderboards                                         |Get-ChessLeaderboards                  |
|PointSystemConfig|/pub/point-system-config                                  |Get-ChessPointSystemConfig             |

### Development

The module is built from the files in this repository with the scripts in the [build](https://github.com/Celerium/Celerium.Chess/tree/main/build) folder. The same steps are run by the GitHub Actions workflows in [.github/workflows](https://github.com/Celerium/Celerium.Chess/tree/main/.github/workflows) on Windows PowerShell 5.1, Windows PowerShell 7+, Linux, & macOS.

|Script                      |Description                                                                                                                  |
|----------------------------|-----------------------------------------------------------------------------------------------------------------------------|
|Install-Prerequisites.ps1   |Installs (or updates to the latest stable version) ModuleBuilder, Pester, Microsoft.PowerShell.PlatyPS, & PSScriptAnalyzer   |
|Get-ChessSpec.ps1           |Downloads the Chess.com [Postman collection](https://www.chess.com/postman/collection-dev.json) to `docs/Chess-Postman.json` (a changed file is archived to `build/Archive` first)|
|Compare-ChessSpec.ps1       |Compares `docs/Chess-Postman.json` with the online collection (added, removed, & changed requests), `-UpdateLocal` replaces the local copy|
|New-PublicFunctions.ps1     |Regenerates every public function, the manifest entries, & `docs/endpoints.csv` from `docs/Chess-Postman.json` & `build/AdditionalEndpoints.json`|
|Invoke-ModuleBuild.ps1      |Builds the module into `build/Celerium.Chess/<version>` (manifest, a single `.psm1`, & the Postman collection)               |
|Invoke-PesterTests.ps1      |Runs the Pester tests against the source or built module                                                                     |
|Invoke-HelpContent.ps1      |Regenerates the GitHub pages documentation in `docs` with Microsoft.PowerShell.PlatyPS                                       |
|Publish-CeleriumModule.ps1  |Publishes the built module to the PowerShell Gallery                                                                         |

```posh
./build/Install-Prerequisites.ps1
./build/Invoke-PesterTests.ps1 -Version 1.1.0 -BuildTarget notBuilt
./build/Invoke-ModuleBuild.ps1 -Version 1.1.0
./build/Invoke-PesterTests.ps1 -Version 1.1.0 -BuildTarget built
./build/Invoke-HelpContent.ps1
```

Chess.com does not publish an OpenAPI spec, the Postman collection is the spec of this module. To pick up new endpoints run `./build/Compare-ChessSpec.ps1` (or `./build/Get-ChessSpec.ps1`) to download the latest collection (or add a documented endpoint to `build/AdditionalEndpoints.json`), add the path of a new endpoint to the `PathRules` of `build/New-PublicFunctions.ps1`, & run `./build/New-PublicFunctions.ps1`. The generator never deletes a file, functions that are no longer generated are moved to `build/Archive`.

**Live tests** make real, read-only GET requests to `https://api.chess.com` (at most 15 requests, one at a time). They are excluded unless the `Live` tag is included and are skipped when the `CHESS_USERNAME` environment variable is not set (the [Live API tests](https://github.com/Celerium/Celerium.Chess/blob/main/.github/workflows/live.yml) workflow runs them weekly with the `CHESS_USERNAME` repository variable):

```posh
$env:CHESS_USERNAME = '<a Chess.com username>'
./build/Invoke-PesterTests.ps1 -Version 1.1.0 -BuildTarget notBuilt -IncludeTag Live -ExcludeTag Online
```

<p align="right">(<a href="#readme-top">back to top</a>)</p>

---

## Contributing

Contributions are what makes the open-source community such an amazing place to learn, inspire, and create. Any contributions you make are **greatly appreciated**.

If you have a suggestion that would make this better, please fork the repo and create a pull request. You can also simply open an issue with the tag "enhancement".
Don't forget to give the project a star! Thanks again!

See the [CONTRIBUTING](https://github.com/Celerium/Celerium.Chess/blob/main/.github/CONTRIBUTING.md) guide for more information about contributing.

<p align="right">(<a href="#readme-top">back to top</a>)</p>

## License

Distributed under the MIT license. See [LICENSE](https://github.com/Celerium/Celerium.Chess/blob/main/LICENSE) for more information.

[![GitHub_License][GitHub_License-shield]][GitHub_License-url]

<p align="right">(<a href="#readme-top">back to top</a>)</p>

<!-- MARKDOWN LINKS & IMAGES -->
<!-- https://www.markdownguide.org/basic-syntax/#reference-style-links -->

[CI-shield]:                        https://img.shields.io/github/actions/workflow/status/Celerium/Celerium.Chess/ci.yml?style=for-the-badge&label=CI
[CI-url]:                           https://github.com/Celerium/Celerium.Chess/actions/workflows/ci.yml

[GitHub_Pages-shield]:              https://img.shields.io/github/actions/workflow/status/celerium/Celerium.Chess/pages%2Fpages-build-deployment?style=for-the-badge&label=GitHub%20Pages
[GitHub_Pages-url]:                 https://github.com/Celerium/Celerium.Chess/actions/workflows/pages/pages-build-deployment

[GitHub_License-shield]:            https://img.shields.io/github/license/celerium/Celerium.Chess?style=for-the-badge
[GitHub_License-url]:               https://github.com/Celerium/Celerium.Chess/blob/main/LICENSE

[PoshGallery_Version-shield]:       https://img.shields.io/powershellgallery/v/Celerium.Chess?include_prereleases&style=for-the-badge
[PoshGallery_Version-url]:          https://www.powershellgallery.com/packages/Celerium.Chess

[PoshGallery_Platforms-shield]:     https://img.shields.io/powershellgallery/p/Celerium.Chess?style=for-the-badge
[PoshGallery_Platforms-url]:        https://www.powershellgallery.com/packages/Celerium.Chess

[PoshGallery_Downloads-shield]:     https://img.shields.io/powershellgallery/dt/Celerium.Chess?style=for-the-badge
[PoshGallery_Downloads-url]:        https://www.powershellgallery.com/packages/Celerium.Chess

[codeSize-shield]:                  https://img.shields.io/github/repo-size/celerium/Celerium.Chess?style=for-the-badge
[codeSize-url]:                     https://github.com/Celerium/Celerium.Chess

[contributors-shield]:              https://img.shields.io/github/contributors/celerium/Celerium.Chess?style=for-the-badge
[contributors-url]:                 https://github.com/Celerium/Celerium.Chess/graphs/contributors

[forks-shield]:                     https://img.shields.io/github/forks/celerium/Celerium.Chess?style=for-the-badge
[forks-url]:                        https://github.com/Celerium/Celerium.Chess/network/members

[stars-shield]:                     https://img.shields.io/github/stars/celerium/Celerium.Chess?style=for-the-badge
[stars-url]:                        https://github.com/Celerium/Celerium.Chess/stargazers

[issues-shield]:                    https://img.shields.io/github/issues/Celerium/Celerium.Chess?style=for-the-badge
[issues-url]:                       https://github.com/Celerium/Celerium.Chess/issues
