<#
.NOTES
    Copyright 1990-2026 Celerium

    NAME: New-PublicFunctions.ps1
    Type: PowerShell

        AUTHOR:  David Schulte
        DATE:    2025-11-01
        EMAIL:   celerium@Celerium.org
        Updated: 2026-11-22

    TODO:

.SYNOPSIS
    Generates the public functions from the Chess.com Postman collection

.DESCRIPTION
    The New-PublicFunctions.ps1 script reads the Chess.com Postman collection (docs\Chess-Postman.json) and
    the additional documented endpoints (build\AdditionalEndpoints.json) and generates a public
    function for every endpoint

    - GET endpoints are generated as Get- functions
    - POST endpoints are generated as New- functions
    - PUT & PATCH endpoints are generated as Set- functions
    - DELETE endpoints are generated as Remove- functions
    - Functions that are not read-only GET functions support -WhatIf & -Confirm (ConfirmImpact High)

    The Chess.com collection only contains GET endpoints, the write verbs are supported
    so that the script keeps working if the API ever changes

    The path of every request in the collection is matched to a path rule in this script, the rule
    defines the path parameters (the collection only contains example values). A request that does
    not match a rule stops the script so that a new endpoint is never skipped silently

    The script also keeps the following files in sync with the generated functions:
        - Celerium.Chess.psd1 (NestedModules, FunctionsToExport, & AliasesToExport)
        - docs\endpoints.csv (every endpoint & every internal function)

    The script never deletes a file. Files in the Public folder that are no longer generated are moved to
    the archive folder (build\Archive\<date>) so nothing is lost

    The output is identical on every operating system & on every run (LF line endings, UTF-8 without BOM,
    culture independent sorting)

    Use build\Get-ChessSpec.ps1 or build\Compare-ChessSpec.ps1 -UpdateLocal to download the latest collection

.PARAMETER ModuleName
    The name of the module to generate functions for

    Example: Celerium.Chess

.PARAMETER JsonSpec
    Path to the Chess.com Postman collection

    By default docs\Chess-Postman.json is used

.PARAMETER AdditionalJsonSpec
    Path to a second Postman collection with endpoints that are documented by Chess.com but are
    not part of the Postman collection

    By default build\AdditionalEndpoints.json is used

.PARAMETER GitHubPageUri
    Base uri of the GitHub pages site which is used for the help .LINK values

.EXAMPLE
    .\New-PublicFunctions.ps1

    Regenerates every public function, the module manifest entries, & the endpoints.csv file

.EXAMPLE
    .\New-PublicFunctions.ps1 -WhatIf

    Shows what would be generated without writing any files

.INPUTS
    N/A

.OUTPUTS
    N/A

.LINK
    https://celerium.org

#>

<############################################################################################
                                        Code
############################################################################################>
#Requires -Version 5.1

#Region     [ Parameters ]

[CmdletBinding(SupportsShouldProcess = $true)]
    param (
        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string]$ModuleName = 'Celerium.Chess',

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string]$JsonSpec,

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string]$AdditionalJsonSpec,

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string]$GitHubPageUri = 'https://celerium.github.io/Celerium.Chess'
    )

#EndRegion  [ Parameters ]

Write-Verbose ''
Write-Verbose "START - $(Get-Date -Format yyyy-MM-dd-HH:mm)"
Write-Verbose ''

$StartDate = Get-Date

#Region     [ Prerequisites ]

$RootPath       = Split-Path -Path $PSScriptRoot -Parent
$ModulePath     = Join-Path -Path $RootPath -ChildPath $ModuleName
$PublicPath     = Join-Path -Path $ModulePath -ChildPath 'Public'
$PrivatePath    = Join-Path -Path $ModulePath -ChildPath 'Private'
$ManifestPath   = Join-Path -Path $ModulePath -ChildPath "$ModuleName.psd1"
$CsvPath        = Join-Path -Path (Join-Path -Path $RootPath -ChildPath 'docs') -ChildPath 'endpoints.csv'
$ArchivePath    = Join-Path -Path (Join-Path -Path (Join-Path -Path $RootPath -ChildPath 'build') -ChildPath 'Archive') -ChildPath (Get-Date -Format 'yyyyMMdd-HHmmss')

if (-not $JsonSpec)             { $JsonSpec = Join-Path -Path (Join-Path -Path $RootPath -ChildPath 'docs') -ChildPath 'Chess-Postman.json' }
if (-not $AdditionalJsonSpec)   { $AdditionalJsonSpec = Join-Path -Path $PSScriptRoot -ChildPath 'AdditionalEndpoints.json' }

foreach ($Spec in $JsonSpec, $AdditionalJsonSpec) {
    if (-not (Test-Path -Path $Spec -PathType Leaf)) { throw "The Postman collection was not found at [ $Spec ]" }
}

$Utf8NoBom = [System.Text.UTF8Encoding]::new($false)

$DocsUri = 'https://www.chess.com/news/view/published-data-api'

# Public functions that are used by the example scripts
$ExampleMap = @{
    'Get-ChessPlayerProfile'                = 'Invoke-PlayerOverviewExample'
    'Get-ChessPlayerStats'                  = 'Invoke-PlayerOverviewExample'
    'Get-ChessPlayerClubs'                  = 'Invoke-PlayerOverviewExample'
    'Get-ChessCountry'                      = 'Invoke-PlayerOverviewExample'
    'Get-ChessPlayerGameArchives'           = 'Invoke-GameArchiveExample'
    'Get-ChessPlayerGameMonthlyArchive'     = 'Invoke-GameArchiveExample'
    'Get-ChessPlayerGameArchivePgn'         = 'Invoke-GameArchiveExample'
    'Get-ChessClubProfile'                  = 'Invoke-ClubOverviewExample'
    'Get-ChessClubMembers'                  = 'Invoke-ClubOverviewExample'
}

#EndRegion  [ Prerequisites ]

#Region     [ Parameter Catalog ]

# Every path parameter that the Chess.com API uses
#   Segment is the PowerShell expression that creates the path segment from the parameter
$ParameterCatalog = @{

    Username    = @{
        Type = 'string'; Pipeline = $true
        Validation  = @("[ValidatePattern('^[A-Za-z0-9_-]+$')]")
        Segment     = '[System.Uri]::EscapeDataString($Username.ToLowerInvariant())'
        Description = "The Chess.com username of the player`nThe username is not case sensitive, it is sent to Chess.com in lower case"
    }

    Title       = @{
        Type = 'string'; Pipeline = $true
        Validation  = @("[ValidateSet('GM', 'WGM', 'IM', 'WIM', 'FM', 'WFM', 'NM', 'WNM', 'CM', 'WCM')]")
        Segment     = '[System.Uri]::EscapeDataString($Title.ToUpperInvariant())'
        Description = "The title abbreviation of the players to list`nAllowed values: GM, WGM, IM, WIM, FM, WFM, NM, WNM, CM, WCM"
    }

    ClubId      = @{
        Type = 'string'; Pipeline = $true
        Validation  = @("[ValidatePattern('^[A-Za-z0-9_-]+$')]")
        Segment     = '[System.Uri]::EscapeDataString($ClubId)'
        Description = "The url ID of the club`nThis is the last part of the club url, such as pro-chess-league-late-qualifier"
    }

    TournamentId = @{
        Type = 'string'; Pipeline = $true
        Validation  = @("[ValidatePattern('^[A-Za-z0-9_-]+$')]")
        Segment     = '[System.Uri]::EscapeDataString($TournamentId)'
        Description = "The url ID of the tournament`nThis is the last part of the tournament url, such as -33rd-chesscom-quick-knockouts-1401-1600"
    }

    Round       = @{
        Type = 'int'
        Validation  = @('[ValidateRange(1, [int]::MaxValue)]')
        Segment     = '$Round'
        Description = 'The round of the tournament'
    }

    Group       = @{
        Type = 'int'
        Validation  = @('[ValidateRange(1, [int]::MaxValue)]')
        Segment     = '$Group'
        Description = 'The group of the tournament round'
    }

    MatchId     = @{
        Type = 'int'
        Validation  = @('[ValidateRange(1, [int]::MaxValue)]')
        Segment     = '$MatchId'
        Description = 'The ID of the team match'
    }

    Board       = @{
        Type = 'int'
        Validation  = @('[ValidateRange(1, [int]::MaxValue)]')
        Segment     = '$Board'
        Description = 'The board number of the team match'
    }

    CountryCode = @{
        Type = 'string'; Pipeline = $true
        Validation  = @("[ValidatePattern('^[A-Za-z]{2}$')]")
        Segment     = '[System.Uri]::EscapeDataString($CountryCode.ToUpperInvariant())'
        Description = "The 2 letter ISO 3166 country code`nThe country code is sent to Chess.com in upper case"
    }

    Year        = @{
        Type = 'int'
        Validation  = @('[ValidateRange(1000, 9999)]')
        Segment     = '$Year'
        Description = 'The 4 digit year of the archive'
    }

    Month       = @{
        Type = 'int'
        Validation  = @('[ValidateRange(1, 12)]')
        Segment     = "'{0:D2}' -f `$Month"
        Description = "The month of the archive`nThe month is sent to Chess.com with 2 digits"
    }

    BaseTime    = @{
        Type = 'int'
        Validation  = @('[ValidateRange(1, [int]::MaxValue)]')
        Segment     = '$BaseTime'
        Description = 'The base time of the time control in seconds'
    }

    Increment   = @{
        Type = 'int'; Mandatory = $false; Default = '0'
        Validation  = @('[ValidateRange(0, [int]::MaxValue)]')
        Segment     = '$Increment'
        Description = "The increment of the time control in seconds`nThe default value is 0"
    }

}

#EndRegion  [ Parameter Catalog ]

#Region     [ Path Rules ]

# A request in the collection is matched to the first rule with the same number of segments & the same literal segments
#   Template    - path with {Placeholders} for the path parameters
#   Description - help text of the endpoint
#   Anchor      - section of the Chess.com documentation page
$PathRules = @(
    @{ Template = '/pub/player/{Username}';                                         Anchor = 'pubapi-endpoint-player';                  Description = 'Get additional details about a player.' }
    @{ Template = '/pub/player/{Username}/stats';                                   Anchor = 'pubapi-endpoint-player-stats';            Description = "Get ratings, win/loss, and other stats about a player's game play, tactics, lessons, and Puzzle Rush score." }
    @{ Template = '/pub/player/{Username}/games';                                   Anchor = 'pubapi-endpoint-games-current';           Description = 'Get the Daily Chess games that a player is currently playing.' }
    @{ Template = '/pub/player/{Username}/games/to-move';                           Anchor = 'pubapi-endpoint-games-tomove';            Description = "Get the Daily Chess games where it is the player's turn to act." }
    @{ Template = '/pub/player/{Username}/games/archives';                          Anchor = 'pubapi-endpoint-games-archive-list';      Description = 'Get the list of monthly archives that are available for a player.' }
    @{ Template = '/pub/player/{Username}/games/live/{BaseTime}/{Increment}';       Anchor = 'pubapi-endpoint-games-live';              Description = 'Get the Live Chess games that a player has finished for a time control.' }
    @{ Template = '/pub/player/{Username}/games/{Year}/{Month}/pgn';                Anchor = 'pubapi-endpoint-games-pgn';               Description = "Get all of the games a player finished in a month in the standard multi-game PGN format`nThe result is text instead of an object" }
    @{ Template = '/pub/player/{Username}/games/{Year}/{Month}';                    Anchor = 'pubapi-endpoint-games-archive';           Description = 'Get the Live and Daily Chess games that a player has finished in a month.' }
    @{ Template = '/pub/player/{Username}/clubs';                                   Anchor = 'pubapi-endpoint-player-clubs';            Description = 'Get the clubs a player is a member of, with the joined date and the last activity date.' }
    @{ Template = '/pub/player/{Username}/matches';                                 Anchor = 'pubapi-endpoint-player-matches';          Description = 'Get the team matches a player has attended, is participating in, or is registered for.' }
    @{ Template = '/pub/player/{Username}/tournaments';                             Anchor = 'pubapi-endpoint-player-tournaments';      Description = 'Get the tournaments a player is registered for, is attending, or has attended in the past.' }
    @{ Template = '/pub/titled/{Title}';                                            Anchor = 'pubapi-endpoint-titled';                  Description = 'Get the usernames of all the players with a chess title.' }
    @{ Template = '/pub/club/{ClubId}';                                             Anchor = 'pubapi-endpoint-club-profile';            Description = 'Get additional details about a club.' }
    @{ Template = '/pub/club/{ClubId}/members';                                     Anchor = 'pubapi-endpoint-club-members';            Description = 'Get the members of a club grouped by their activity level (weekly, monthly, all time).' }
    @{ Template = '/pub/club/{ClubId}/matches';                                     Anchor = 'pubapi-endpoint-club-matches';            Description = 'Get the daily and club matches of a club grouped by status (registered, in progress, finished).' }
    @{ Template = '/pub/tournament/{TournamentId}';                                 Anchor = 'pubapi-endpoint-tournament-profile';      Description = 'Get details about a daily, live, or arena tournament.' }
    @{ Template = '/pub/tournament/{TournamentId}/{Round}';                         Anchor = 'pubapi-endpoint-tournament-round';        Description = 'Get details about a round of a tournament.' }
    @{ Template = '/pub/tournament/{TournamentId}/{Round}/{Group}';                 Anchor = 'pubapi-endpoint-tournament-round-group';  Description = 'Get details about a group of a tournament round, its players, and its games.' }
    @{ Template = '/pub/match/live/{MatchId}';                                      Anchor = 'pubapi-endpoint-matches-live';            Description = "Get details about a live team match and the players playing that match`nAfter the match is finished each player has a link to their stats endpoint" }
    @{ Template = '/pub/match/live/{MatchId}/{Board}';                              Anchor = 'pubapi-endpoint-matches-live';            Description = "Get details about a board of a live team match`nOnly in-progress or finished games are included, so there may be one or two games" }
    @{ Template = '/pub/match/{MatchId}';                                           Anchor = 'pubapi-endpoint-match-profile';           Description = "Get details about a daily team match and the players playing that match`nAfter the match is finished each player has a link to their stats endpoint" }
    @{ Template = '/pub/match/{MatchId}/{Board}';                                   Anchor = 'pubapi-endpoint-match-board';             Description = "Get details about a board of a daily team match`nOnly in-progress or finished games are included, so there may be one or two games" }
    @{ Template = '/pub/country/{CountryCode}';                                     Anchor = 'pubapi-endpoint-country-profile';         Description = 'Get additional details about a country.' }
    @{ Template = '/pub/country/{CountryCode}/players';                             Anchor = 'pubapi-endpoint-country-players';         Description = 'Get the usernames of the players who identify themselves as being in a country.' }
    @{ Template = '/pub/country/{CountryCode}/clubs';                               Anchor = 'pubapi-endpoint-country-clubs';           Description = 'Get the urls of the clubs that are in or associated with a country.' }
    @{ Template = '/pub/puzzle';                                                    Anchor = 'pubapi-daily-puzzle';                     Description = 'Get information about the daily puzzle of Chess.com.' }
    @{ Template = '/pub/puzzle/random';                                             Anchor = 'pubapi-random-daily-puzzle';              Description = 'Get information about a randomly picked daily puzzle.' }
    @{ Template = '/pub/streamers';                                                 Anchor = 'pubapi-streamers';                        Description = 'Get information about the Chess.com streamers.' }
    @{ Template = '/pub/leaderboards';                                              Anchor = 'pubapi-leaderboards';                     Description = 'Get the top 50 players of daily games, live games, tactics, and lessons.' }
    @{ Template = '/pub/point-system-config';                                       Anchor = '';                                        Description = 'Get the point system configuration that is published by Chess.com.' }
)

#EndRegion  [ Path Rules ]

#Region     [ Helper Functions ]

function ConvertTo-PascalCase {
    param ([string]$Text)
    $Parts = $Text -split '[^A-Za-z0-9]+' | Where-Object { $_ }
    -join ($Parts | ForEach-Object { $_.Substring(0, 1).ToUpperInvariant() + $_.Substring(1).ToLowerInvariant() })
}

function Get-OrdinalSort {
    # Culture independent sorting so that every operating system generates identical files
    param (
        [object[]]$Items,
        [scriptblock]$Key = { $_ }
    )

    if ($Items.Count -le 1) { return $Items }

    # The keys are sorted together with the item indexes, PowerShell passes a copy of an [object[]] items array to
    # [System.Array]::Sort so sorting the items directly would leave them in their original order
    $Keys   = [string[]]@($Items | ForEach-Object { "$(& $Key)" })
    $Order  = [int[]]@(0..($Items.Count - 1))
    [System.Array]::Sort($Keys, $Order, [System.StringComparer]::Ordinal)

    return @($Order | ForEach-Object { $Items[$_] })
}

function Get-CollectionRequest {
    # Flattens the folders of a Postman collection into a list of requests
    param ($Items, [string]$Folder = '', [string]$Source)

    foreach ($Item in $Items) {

        if ($Item.item) {
            $Name = if ($Folder) { $Folder } else { $Item.name }
            Get-CollectionRequest -Items $Item.item -Folder $Name -Source $Source
            continue
        }

        $Url = if ($Item.request.url -is [string]) { $Item.request.url } else { $Item.request.url.raw }
        if ($Url -match '\?') { throw "The request [ $($Item.name) ] uses a query string, query strings are not supported by this script yet - [ $Url ]" }

        [PSCustomObject]@{
            Folder  = $Folder
            Name    = $Item.name
            Method  = "$($Item.request.method)".ToUpperInvariant()
            Path    = ([System.Uri]$Url).AbsolutePath.TrimEnd('/')
            Source  = $Source
        }

    }
}

function Find-PathRule {
    param ([string]$Path)

    $Segments = $Path.Trim('/') -split '/'

    foreach ($Rule in $PathRules) {

        $RuleSegments = $Rule.Template.Trim('/') -split '/'
        if ($RuleSegments.Count -ne $Segments.Count) { continue }

        $Values = [ordered]@{}
        $IsMatch = $true

        for ($Index = 0; $Index -lt $Segments.Count; $Index++) {
            if ($RuleSegments[$Index] -match '^\{(.+)\}$') { $Values[$Matches[1]] = $Segments[$Index] }
            elseif ($RuleSegments[$Index] -cne $Segments[$Index]) { $IsMatch = $false; break }
        }

        if ($IsMatch) { return [PSCustomObject]@{ Rule = $Rule; Values = $Values } }

    }

    throw "No path rule matches [ $Path ], add a rule to the PathRules in New-PublicFunctions.ps1"
}

function Get-SampleValue {
    param ([string]$Name, [string]$Value)

    if ($ParameterCatalog[$Name].Type -eq 'int') { return [string][int]$Value }
    return "'$Value'"
}

function ConvertTo-HelpBlock {
    param ([string]$Text, [int]$Indent = 8)
    $Pad = ' ' * $Indent
    (($Text -split "`n") | ForEach-Object { if ($_ -eq '') { '' } else { $Pad + $_ } }) -join "`n"
}

function Get-FunctionCode {
    param ($Endpoint)

    $Name       = $Endpoint.Function
    $IsWrite    = $Endpoint.Method -ne 'GET'
    $Parameters = @($Endpoint.Parameters)

    # Parameters
    $ParamLines = [System.Collections.Generic.List[string]]::new()
    $Position   = 0

    foreach ($ParameterName in $Parameters) {

        $Catalog    = $ParameterCatalog[$ParameterName]
        $Mandatory  = if ($Catalog.ContainsKey('Mandatory')) { $Catalog.Mandatory } else { $true }

        $Attributes = @("Mandatory = `$$($Mandatory.ToString().ToLowerInvariant())", "Position = $Position")
        if ($Catalog.Pipeline) { $Attributes += 'ValueFromPipeline = $true' }
        $Attributes += 'ValueFromPipelineByPropertyName = $true'

        $ParamLines.Add("        [Parameter($($Attributes -join ', '))]")
        foreach ($Validation in $Catalog.Validation) { $ParamLines.Add("        $Validation") }

        $Default = if ($Catalog.Default) { " = $($Catalog.Default)" } else { '' }
        $ParamLines.Add("        [$($Catalog.Type)]`$$ParameterName$Default,")
        $ParamLines.Add('')

        $Position++

    }

    if ($IsWrite) {
        $ParamLines.Add('        [Parameter(Mandatory = $false)]')
        $ParamLines.Add('        [object]$Data,')
        $ParamLines.Add('')
    }

    if ($ParamLines.Count -gt 0) { $ParamLines.RemoveAt($ParamLines.Count - 1) }
    if ($ParamLines.Count -gt 0) { $ParamLines[$ParamLines.Count - 1] = $ParamLines[$ParamLines.Count - 1].TrimEnd(',') }

    # Help
    $Help = [System.Collections.Generic.List[string]]::new()
    $Help.Add('<#')
    $Help.Add('    .SYNOPSIS')
    $Help.Add("        $($Endpoint.Title)")
    $Help.Add('')
    $Help.Add('    .DESCRIPTION')
    $Help.Add("        The $Name cmdlet invokes the $($Endpoint.Method) method of the $($Endpoint.Path) endpoint ($($Endpoint.Title))")
    $Help.Add('')
    $Help.Add((ConvertTo-HelpBlock -Text $Endpoint.Description))

    if ($IsWrite) {
        $Help.Add('')
        $Help.Add('        This is a write function. It changes data in Chess.com. Use -WhatIf to see the request without sending it')
    }

    foreach ($ParameterName in $Parameters) {
        $Help.Add('')
        $Help.Add("    .PARAMETER $ParameterName")
        $Help.Add((ConvertTo-HelpBlock -Text $ParameterCatalog[$ParameterName].Description))
    }

    if ($IsWrite) {
        $Help.Add('')
        $Help.Add('    .PARAMETER Data')
        $Help.Add('        The object that is sent as the JSON request body')
    }

    $WhatIf = if ($IsWrite) { ' -WhatIf' } else { '' }

    $Help.Add('')
    $Help.Add('    .EXAMPLE')
    $Help.Add("        $Name$($Endpoint.ExampleArguments)$WhatIf")
    $Help.Add('')
    $Help.Add("        $(if ($IsWrite) { "Shows the $($Endpoint.Method) request to the $($Endpoint.Path) endpoint without sending it" } else { "Returns the result of the $($Endpoint.Path) endpoint" })")

    if ($Endpoint.PipelineExample) {
        $Help.Add('')
        $Help.Add('    .EXAMPLE')
        $Help.Add("        $($Endpoint.PipelineExample)")
        $Help.Add('')
        $Help.Add("        Sends each value from the pipeline to the $($Endpoint.Path) endpoint")
    }

    $Help.Add('')
    $Help.Add('    .NOTES')
    $Help.Add("        Endpoint : $($Endpoint.Method) $($Endpoint.Path)")
    $Help.Add('')
    $Help.Add('    .LINK')
    $Help.Add("        $GitHubPageUri/site/$($Endpoint.Category)/$Name.html")
    $Help.Add('')
    $Help.Add('    .LINK')
    $Help.Add("        $DocsUri$(if ($Endpoint.Anchor) { '#' + $Endpoint.Anchor })")
    $Help.Add('#>')

    # Code
    $Binding    = if ($IsWrite) { "[CmdletBinding(SupportsShouldProcess = `$true, ConfirmImpact = 'High')]" } else { '[CmdletBinding()]' }

    $PathCode   = $Endpoint.Path
    foreach ($ParameterName in $Parameters) {
        $PathCode = $PathCode.Replace("{$ParameterName}", "`$($($ParameterCatalog[$ParameterName].Segment))")
    }
    # Segments that are only a variable do not need a sub expression
    $PathCode   = [regex]::Replace($PathCode, '\$\((\$[A-Za-z]+)\)', '$1')

    $Code = [System.Collections.Generic.List[string]]::new()
    $Code.Add("function $Name {")
    foreach ($Line in $Help) { $Code.Add($Line) }
    $Code.Add('')
    $Code.Add("    $Binding")
    if ($ParamLines.Count -gt 0) {
        $Code.Add('    param (')
        foreach ($Line in $ParamLines) { $Code.Add($Line) }
        $Code.Add('    )')
    }
    else { $Code.Add('    param ()') }
    $Code.Add('')
    $Code.Add('    begin {')
    $Code.Add('')
    $Code.Add('        $FunctionName   = $MyInvocation.InvocationName')
    $Code.Add("        `$ParameterName  = `$FunctionName + '_Parameters' -replace '-', '_'")
    $Code.Add('')
    $Code.Add('    }')
    $Code.Add('')
    $Code.Add('    process {')
    $Code.Add('')
    $Code.Add('        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"')
    $Code.Add('')
    $Code.Add("        `$ResourceUri = `"$PathCode`"")
    $Code.Add('')
    $Code.Add('        $InvokeParams = @{')
    $Code.Add("            Method      = '$($Endpoint.Method)'")
    $Code.Add('            ResourceUri = $ResourceUri')
    $Code.Add('        }')
    if ($IsWrite) {
        $Code.Add('')
        $Code.Add('        if ($PSBoundParameters.ContainsKey(''Data'')) { $InvokeParams.Data = $Data }')
    }
    $Code.Add('')
    $Code.Add('        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false')
    $Code.Add('')

    if ($IsWrite) {
        $Code.Add("        if (`$PSCmdlet.ShouldProcess(`$ResourceUri, `"`$FunctionName ($($Endpoint.Method))`")) {")
        $Code.Add('            return Invoke-ChessRequest @InvokeParams')
        $Code.Add('        }')
    }
    else { $Code.Add('        return Invoke-ChessRequest @InvokeParams') }

    $Code.Add('')
    $Code.Add('    }')
    $Code.Add('')
    $Code.Add('    end {}')
    $Code.Add('')
    $Code.Add('}')

    return $Code
}

function ConvertTo-CsvLine {
    param ([string[]]$Values)
    ($Values | ForEach-Object { if ($_ -match '[",\r\n]') { '"' + ($_ -replace '"', '""') + '"' } else { $_ } }) -join ','
}

#EndRegion  [ Helper Functions ]

#Region     [ Read Collections ]

$Requests = [System.Collections.Generic.List[object]]::new()

foreach ($Entry in @(@{ Path = $JsonSpec; Source = 'Chess-Postman.json' }, @{ Path = $AdditionalJsonSpec; Source = 'PubAPI documentation' })) {
    $Collection = [System.IO.File]::ReadAllText($Entry.Path) | ConvertFrom-Json
    foreach ($Request in @(Get-CollectionRequest -Items $Collection.item -Source $Entry.Source)) { $Requests.Add($Request) }
}

Write-Verbose " - (1/3) - $(Get-Date -Format MM-dd-HH:mm) - Found [ $($Requests.Count) ] requests"

$Endpoints  = [System.Collections.Generic.List[object]]::new()
$UsedNames  = @{}

foreach ($Request in $Requests) {

    $Verb = switch ($Request.Method) {
        'GET'       { 'Get' }
        'POST'      { 'New' }
        'PUT'       { 'Set' }
        'PATCH'     { 'Set' }
        'DELETE'    { 'Remove' }
        default     { throw "The method [ $($Request.Method) ] of [ $($Request.Name) ] is not supported" }
    }

    $Noun = ConvertTo-PascalCase -Text $Request.Name
    $Name = "$Verb-Chess$Noun"

    # A PUT & a PATCH of the same request get the method added to the name
    if ($UsedNames.ContainsKey($Name)) { $Name = $Name + (ConvertTo-PascalCase -Text $Request.Method) }
    if ($UsedNames.ContainsKey($Name)) { throw "The function name [ $Name ] is used more than once" }

    $Match      = Find-PathRule -Path $Request.Path
    $Template   = $Match.Rule.Template
    $Parameters = @($Match.Values.Keys)

    foreach ($ParameterName in $Parameters) {
        if (-not $ParameterCatalog.ContainsKey($ParameterName)) { throw "The path parameter [ $ParameterName ] of [ $Template ] is not in the ParameterCatalog" }
    }

    # Required parameters have to be listed before the optional parameters
    $Parameters = @($Parameters | Where-Object { $ParameterCatalog[$_].Mandatory -ne $false }) + @($Parameters | Where-Object { $ParameterCatalog[$_].Mandatory -eq $false })

    $ExampleArguments = (($Parameters | Where-Object { $ParameterCatalog[$_].Mandatory -ne $false } | ForEach-Object { " -$_ $(Get-SampleValue -Name $_ -Value $Match.Values[$_])" }) -join '')

    $PipelineExample = $null
    $First = $Parameters | Select-Object -First 1
    if ($First -and $ParameterCatalog[$First].Pipeline) {
        $Rest = (($Parameters | Select-Object -Skip 1 | Where-Object { $ParameterCatalog[$_].Mandatory -ne $false } | ForEach-Object { " -$_ $(Get-SampleValue -Name $_ -Value $Match.Values[$_])" }) -join '')
        $PipelineExample = "$(Get-SampleValue -Name $First -Value $Match.Values[$First]) | $Name$Rest"
    }

    $UsedNames[$Name] = $true

    $Endpoints.Add([PSCustomObject]@{
        Function            = $Name
        Title               = $Request.Name
        Category            = ConvertTo-PascalCase -Text $Request.Folder
        Method              = $Request.Method
        Path                = $Template
        Parameters          = $Parameters
        Description         = $Match.Rule.Description
        Anchor              = $Match.Rule.Anchor
        ExampleArguments    = $ExampleArguments
        PipelineExample     = $PipelineExample
        Source              = $Request.Source
    })

}

#EndRegion  [ Read Collections ]

Write-Verbose " - (2/3) - $(Get-Date -Format MM-dd-HH:mm) - Generating [ $($Endpoints.Count) ] functions"

#Region     [ Write Functions ]

if (-not (Test-Path -Path $PublicPath -PathType Container)) { New-Item -Path $PublicPath -ItemType Directory > $null }

$ExpectedFiles = [System.Collections.Generic.List[string]]::new()

foreach ($Endpoint in $Endpoints) {

    $CategoryPath = Join-Path -Path $PublicPath -ChildPath $Endpoint.Category
    $FilePath     = Join-Path -Path $CategoryPath -ChildPath "$($Endpoint.Function).ps1"
    $ExpectedFiles.Add($FilePath)

    if ($PSCmdlet.ShouldProcess($FilePath, 'Write function')) {
        if (-not (Test-Path -Path $CategoryPath -PathType Container)) { New-Item -Path $CategoryPath -ItemType Directory > $null }
        [System.IO.File]::WriteAllText($FilePath, ((Get-FunctionCode -Endpoint $Endpoint) -join "`n") + "`n", $Utf8NoBom)
    }

}

# Functions that are no longer in the collections are moved to the archive folder, nothing is deleted
$StaleFiles = @(Get-ChildItem -Path $PublicPath -File -Recurse | Where-Object { $_.FullName -notin $ExpectedFiles })

foreach ($StaleFile in $StaleFiles) {

    $ArchiveFile = Join-Path -Path $ArchivePath -ChildPath $StaleFile.FullName.Substring($ModulePath.Length + 1)

    if ($PSCmdlet.ShouldProcess($StaleFile.FullName, "Move to [ $ArchiveFile ]")) {
        New-Item -Path (Split-Path -Path $ArchiveFile -Parent) -ItemType Directory -Force > $null
        Move-Item -Path $StaleFile.FullName -Destination $ArchiveFile -Force
    }

}

# Empty category folders are left behind after a move
foreach ($Folder in (Get-ChildItem -Path $PublicPath -Directory)) {
    if (-not (Get-ChildItem -Path $Folder.FullName -Recurse -Force)) {
        if ($PSCmdlet.ShouldProcess($Folder.FullName, 'Remove empty folder')) { Remove-Item -Path $Folder.FullName -Force }
    }
}

#EndRegion  [ Write Functions ]

Write-Verbose " - (3/3) - $(Get-Date -Format MM-dd-HH:mm) - Updating the manifest & endpoints.csv"

#Region     [ Manifest & CSV ]

$SourceFiles = @(Get-ChildItem -Path $PrivatePath, $PublicPath -Filter '*.ps1' -File -Recurse)
$SourceFiles = Get-OrdinalSort -Items $SourceFiles -Key { $_.FullName.Substring($ModulePath.Length + 1).Replace('\', '/') }

# Private functions are loaded first
$PrivateFiles   = @($SourceFiles | Where-Object { $_.FullName.StartsWith($PrivatePath) })
$PublicFiles    = @($SourceFiles | Where-Object { $_.FullName.StartsWith($PublicPath) })
$SourceFiles    = $PrivateFiles + $PublicFiles

$ModuleFileEntries  = foreach ($File in $SourceFiles) { $File.FullName.Substring($ModulePath.Length + 1).Replace('\', '/') }

$FunctionNames  = [System.Collections.Generic.List[string]]::new()
$AliasNames     = [System.Collections.Generic.List[string]]::new()
$InternalRows   = [System.Collections.Generic.List[object]]::new()

foreach ($File in $SourceFiles) {

    $Ast = [System.Management.Automation.Language.Parser]::ParseFile($File.FullName, [ref]$null, [ref]$null)

    foreach ($Function in @($Ast.EndBlock.Statements | Where-Object { $_ -is [System.Management.Automation.Language.FunctionDefinitionAst] })) {

        $FunctionNames.Add($Function.Name)

        $AliasAttribute = $Function.Body.ParamBlock.Attributes | Where-Object { $_.TypeName.Name -eq 'Alias' }
        foreach ($Alias in $AliasAttribute.PositionalArguments) { $AliasNames.Add($Alias.Value) }

        if ($File.FullName.StartsWith($PrivatePath)) {
            $Method = switch -Regex ($Function.Name) {
                '^Remove-'                      { 'DELETE' }
                '^(Add|Export|Import)-'         { 'PUT' }
                default                         { 'GET' }
            }
            $InternalRows.Add([PSCustomObject]@{ Category = 'Internal'; EndpointUri = ''; Method = $Method; Function = $Function.Name; Example = 'N/A'; Complete = 'Yes'; Notes = ''; Source = 'Module' })
        }

    }

}

$QuotedModules      = ($ModuleFileEntries | ForEach-Object { "                    '$_'" }) -join ",`n"
$QuotedFunctions    = (Get-OrdinalSort -Items @($FunctionNames) | ForEach-Object { "        '$_'" }) -join ",`n"
$QuotedAliases      = (Get-OrdinalSort -Items @($AliasNames)    | ForEach-Object { "        '$_'" }) -join ",`n"

if ($PSCmdlet.ShouldProcess($ManifestPath, 'Update NestedModules, FunctionsToExport, & AliasesToExport')) {

    $Manifest = [System.IO.File]::ReadAllText($ManifestPath)

    # The entries are found by the comments that follow them, a missing comment would silently skip an update
    foreach ($Anchor in '# Functions to export', '# Cmdlets to export', '# List of all modules') {
        if (-not $Manifest.Contains($Anchor)) { throw "The manifest [ $ManifestPath ] does not contain the [ $Anchor ] comment that is used to find the generated entries" }
    }

    $Manifest = [regex]::Replace($Manifest, '(?s)    NestedModules = .*?(?=\r?\n\r?\n    # Functions to export)',  { "    NestedModules = @(`n$QuotedModules`n    )" })
    $Manifest = [regex]::Replace($Manifest, '(?s)    FunctionsToExport = .*?(?=\r?\n\r?\n    # Cmdlets to export)',  { "    FunctionsToExport = @(`n$QuotedFunctions`n    )" })
    $Manifest = [regex]::Replace($Manifest, '(?s)    AliasesToExport = .*?(?=\r?\n\r?\n    # List of all modules)', { "    AliasesToExport = @(`n$QuotedAliases`n    )" })

    [System.IO.File]::WriteAllText($ManifestPath, $Manifest, $Utf8NoBom)

}

$CsvRows = [System.Collections.Generic.List[object]]::new()
foreach ($Row in $InternalRows) { $CsvRows.Add($Row) }

foreach ($Endpoint in $Endpoints) {

    $Example = if ($ExampleMap.ContainsKey($Endpoint.Function)) { $ExampleMap[$Endpoint.Function] } else { 'N/A' }

    $CsvRows.Add([PSCustomObject]@{
        Category    = $Endpoint.Category
        EndpointUri = $Endpoint.Path
        Method      = $Endpoint.Method
        Function    = $Endpoint.Function
        Example     = $Example
        Complete    = 'Yes'
        Notes       = $Endpoint.Description.Split("`n")[0]
        Source      = $Endpoint.Source
    })

}

if ($PSCmdlet.ShouldProcess($CsvPath, 'Update endpoints.csv')) {

    $Columns    = 'Category', 'EndpointUri', 'Method', 'Function', 'Example', 'Complete', 'Notes', 'Source'
    $CsvLines   = @(ConvertTo-CsvLine -Values $Columns) + @($CsvRows | ForEach-Object { $Row = $_; ConvertTo-CsvLine -Values @($Columns | ForEach-Object { "$($Row.$_)" }) })

    [System.IO.File]::WriteAllText($CsvPath, ($CsvLines -join "`n") + "`n", $Utf8NoBom)

}

#EndRegion  [ Manifest & CSV ]

Write-Verbose ''
Write-Verbose "END - $(Get-Date -Format yyyy-MM-dd-HH:mm)"
Write-Verbose ''

$TimeToComplete = New-TimeSpan -Start $StartDate -End (Get-Date)
Write-Verbose 'Time to complete'
Write-Verbose ($TimeToComplete | Select-Object * -ExcludeProperty Ticks, Total*, Milli* | Out-String)
