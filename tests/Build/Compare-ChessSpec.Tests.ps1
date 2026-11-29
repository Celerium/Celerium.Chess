<#
.NOTES
    Copyright 1990-2027 Celerium

    NAME: Compare-ChessSpec.Tests.ps1
    Type: PowerShell

.SYNOPSIS
    Pester tests for the build\Compare-ChessSpec.ps1 script

.DESCRIPTION
    Pester tests for the Compare-ChessSpec.ps1 script

    No online requests are made, small Postman collections are used with the -ReferencePath parameter & the
    download is mocked. The tests run against a copy of the repository layout in the temp folder so the docs
    folder of the repository is never changed

.PARAMETER ModuleName
    The name of the local module to import

    Not used by these tests, the parameter exists because every test file receives the same data

.PARAMETER Version
    The version of the local module to import

    Not used by these tests

.PARAMETER BuildTarget
    Which version of the module to run tests against

    Not used by these tests

.LINK
    https://celerium.org

#>

#Requires -Version 5.1
#Requires -Modules @{ ModuleName='Pester'; ModuleVersion='6.0.0' }

[CmdletBinding()]
param (
    [Parameter(Mandatory = $false)]
    [string]$ModuleName = 'Celerium.Chess',

    [Parameter(Mandatory = $false)]
    [string]$Version,

    [Parameter(Mandatory = $false)]
    [string]$BuildTarget
)

BeforeDiscovery {
    $PesterTestName = (Get-Item -Path $PSCommandPath).Name
}

BeforeAll {

    $TestsPath = $PSScriptRoot
    while ($TestsPath -and -not (Test-Path -Path (Join-Path -Path $TestsPath -ChildPath 'TestHelper.ps1'))) { $TestsPath = Split-Path -Path $TestsPath -Parent }
    . (Join-Path -Path $TestsPath -ChildPath 'TestHelper.ps1')

    $ScriptPath = Join-Path -Path (Join-Path -Path (Get-TestRootPath) -ChildPath 'build') -ChildPath 'Compare-ChessSpec.ps1'

    # A copy of the repository layout so that -UpdateLocal never touches the real collection
    $RepoPath = Join-Path -Path ([System.IO.Path]::GetTempPath()) -ChildPath "Celerium.Chess_SpecTest_$([guid]::NewGuid().ToString('N'))"
    New-Item -Path (Join-Path $RepoPath 'build'), (Join-Path $RepoPath 'docs') -ItemType Directory -Force > $null
    Copy-Item -Path $ScriptPath -Destination (Join-Path $RepoPath 'build')
    $TestScript = Join-Path -Path (Join-Path $RepoPath 'build') -ChildPath 'Compare-ChessSpec.ps1'

    $BaseCollection = @'
{
  "info": { "name": "Chess.com API", "schema": "https://schema.getpostman.com/json/collection/v2.0.0/collection.json" },
  "item": [
    {
      "name": "Player",
      "item": [
        { "name": "Player Profile", "request": { "method": "GET", "url": "https://api.chess.com/pub/player/erik" } },
        { "name": "Player Stats", "request": { "method": "GET", "url": "https://api.chess.com/pub/player/erik/stats" } }
      ]
    },
    {
      "name": "Club",
      "item": [
        { "name": "Club Profile", "request": { "method": "GET", "url": "https://api.chess.com/pub/club/chess-com-developer-community" } }
      ]
    }
  ]
}
'@

    $LocalPath = Join-Path -Path (Join-Path -Path $RepoPath -ChildPath 'docs') -ChildPath 'Chess-Postman.json'
    [System.IO.File]::WriteAllText($LocalPath, $BaseCollection)

    # The additional endpoints file lists one request that the online collection adds in a test below
    $Additional = '{ "info": { "name": "x", "schema": "https://schema.getpostman.com/json/collection/v2.0.0/collection.json" }, "item": [ { "name": "Player", "item": [ { "name": "Player Team Matches", "request": { "method": "GET", "url": "https://api.chess.com/pub/player/erik/matches" } } ] } ] }'
    [System.IO.File]::WriteAllText((Join-Path -Path (Join-Path -Path $RepoPath -ChildPath 'build') -ChildPath 'AdditionalEndpoints.json'), $Additional)

    function New-ReferenceCollection {
        # Creates a changed copy of the base collection & returns its path
        param ([string]$Name, [scriptblock]$Change)

        $Collection = $BaseCollection | ConvertFrom-Json
        & $Change $Collection
        $Path = Join-Path -Path $RepoPath -ChildPath $Name
        [System.IO.File]::WriteAllText($Path, ($Collection | ConvertTo-Json -Depth 20))
        return $Path
    }

    # Nothing in these tests may reach the network
    Mock Invoke-RestMethod { throw 'Unexpected un-mocked request' }
    Mock Invoke-WebRequest { throw 'Unexpected un-mocked request' }

}

AfterAll {
    if ($RepoPath -and (Test-Path -Path $RepoPath)) { Remove-Item -Path $RepoPath -Recurse -Force -ErrorAction SilentlyContinue }
}

Describe "Testing the [ Compare-ChessSpec ] script with [ $PesterTestName ]" -Tag @('build') {

    Context "Identical collections" {

        It "Reports a copy of the collection as identical" {
            $Copy = Join-Path -Path $RepoPath -ChildPath 'copy.json'
            Copy-Item -Path $LocalPath -Destination $Copy
            $Result = & $TestScript -ReferencePath $Copy
            $Result.Identical | Should -BeTrue
            $Result.LocalRequests | Should -Be 3
            @($Result.AddedEndpoints).Count | Should -Be 0
        }

        It "Reports a collection that only has different formatting as identical" {
            $Reformatted = New-ReferenceCollection -Name 'reformatted.json' -Change { param($C) }
            (Get-FileHash -Path $Reformatted).Hash | Should -Not -Be (Get-FileHash -Path $LocalPath).Hash
            (& $TestScript -ReferencePath $Reformatted).Identical | Should -BeTrue
        }

    }

    Context "Differences" {

        It "Reports added, removed, & changed requests" {
            $Reference = New-ReferenceCollection -Name 'changed.json' -Change {
                param($C)
                $C.item[0].item[0].name = 'Player Profile Renamed'
                $C.item[0].item = @($C.item[0].item[0], [PSCustomObject]@{ name = 'Player Team Matches'; request = [PSCustomObject]@{ method = 'GET'; url = 'https://api.chess.com/pub/player/erik/matches' } })
                $C.item = @($C.item[0])
            }

            $Result = & $TestScript -ReferencePath $Reference

            $Result.Identical | Should -BeFalse
            $Result.AddedEndpoints | Should -Be @('GET /pub/player/erik/matches')
            $Result.RemovedEndpoints | Should -Be @('GET /pub/club/chess-com-developer-community', 'GET /pub/player/erik/stats')
            $Result.ChangedEndpoints.Endpoint | Should -Be 'GET /pub/player/erik'
            $Result.ChangedEndpoints.Changes | Should -Be 'name'
            $Result.AlsoInAdditionalEndpoints | Should -Be @('GET /pub/player/erik/matches')
        }

        It "Reports a request that moved to a different folder as changed" {
            $Reference = New-ReferenceCollection -Name 'moved.json' -Change { param($C) $C.item[1].name = 'Clubs' }
            $Result = & $TestScript -ReferencePath $Reference
            $Result.ChangedEndpoints.Endpoint | Should -Be 'GET /pub/club/chess-com-developer-community'
            $Result.ChangedEndpoints.Changes | Should -Be 'folder'
        }

        It "Throws with -FailOnDifference" {
            $Reference = New-ReferenceCollection -Name 'fail.json' -Change { param($C) $C.item[0].item[1].request.method = 'POST' }
            { & $TestScript -ReferencePath $Reference -FailOnDifference } | Should -Throw '*1 endpoints added, 1 removed*'
        }

        It "Compares with the online collection" {
            $Bytes = [System.IO.File]::ReadAllBytes($LocalPath)
            Mock Invoke-WebRequest { [PSCustomObject]@{ RawContentStream = [System.IO.MemoryStream]::new($Bytes) } } -ParameterFilter { $Uri -eq 'https://www.chess.com/postman/collection-dev.json' }

            $Result = & $TestScript

            $Result.Identical | Should -BeTrue
            $Result.Source | Should -Be 'https://www.chess.com/postman/collection-dev.json'
            Should -Invoke Invoke-WebRequest -Times 1 -Exactly -ParameterFilter { $Uri -eq 'https://www.chess.com/postman/collection-dev.json' }
        }

    }

    Context "Validation" {

        It "Throws when the reference collection is not a Postman collection" {
            $Path = Join-Path -Path $RepoPath -ChildPath 'openapi.json'
            [System.IO.File]::WriteAllText($Path, '{ "openapi": "3.0.0", "info": { "version": "1" }, "paths": {} }')
            { & $TestScript -ReferencePath $Path } | Should -Throw '*not a Postman collection*'
        }

        It "Throws when the reference collection is not valid JSON" {
            $Path = Join-Path -Path $RepoPath -ChildPath 'bad.json'
            [System.IO.File]::WriteAllText($Path, '<html>')
            { & $TestScript -ReferencePath $Path } | Should -Throw '*not valid JSON*'
        }

        It "Throws when the local collection does not exist" {
            { & $TestScript -LocalPath (Join-Path $RepoPath 'missing.json') -ReferencePath $LocalPath } | Should -Throw '*not found*'
        }

    }

    Context "Update local" {

        It "Does not change the local collection with -WhatIf" {
            $Before     = (Get-FileHash -Path $LocalPath).Hash
            $Reference  = New-ReferenceCollection -Name 'whatif.json' -Change { param($C) $C.item[0].item[0].name = 'Changed' }
            $Result     = & $TestScript -ReferencePath $Reference -UpdateLocal -WhatIf
            $Result.Updated | Should -BeFalse
            (Get-FileHash -Path $LocalPath).Hash | Should -Be $Before
        }

        It "Replaces the local collection & archives the old one" {
            $Before     = (Get-FileHash -Path $LocalPath).Hash
            $Reference  = New-ReferenceCollection -Name 'update.json' -Change { param($C) $C.item[0].item[0].name = 'Changed' }
            $Result     = & $TestScript -ReferencePath $Reference -UpdateLocal

            $Result.Updated | Should -BeTrue
            (Get-FileHash -Path $LocalPath).Hash | Should -Be (Get-FileHash -Path $Reference).Hash
            (Get-FileHash -Path $Result.ArchivePath).Hash | Should -Be $Before
        }

    }

}
