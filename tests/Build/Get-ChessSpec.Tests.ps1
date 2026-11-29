<#
.NOTES
    Copyright 1990-2027 Celerium

    NAME: Get-ChessSpec.Tests.ps1
    Type: PowerShell

.SYNOPSIS
    Pester tests for the build\Get-ChessSpec.ps1 script

.DESCRIPTION
    Pester tests for the Get-ChessSpec.ps1 script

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

    $BuildPath = Join-Path -Path (Get-TestRootPath) -ChildPath 'build'

    $RepoPath = Join-Path -Path ([System.IO.Path]::GetTempPath()) -ChildPath "Celerium.Chess_GetSpecTest_$([guid]::NewGuid().ToString('N'))"
    New-Item -Path (Join-Path $RepoPath 'build'), (Join-Path $RepoPath 'docs') -ItemType Directory -Force > $null
    Copy-Item -Path (Join-Path $BuildPath 'Get-ChessSpec.ps1') -Destination (Join-Path $RepoPath 'build')

    $GetScript  = Join-Path -Path (Join-Path $RepoPath 'build') -ChildPath 'Get-ChessSpec.ps1'
    $DocsPath   = Join-Path -Path $RepoPath -ChildPath 'docs'
    $SpecPath   = Join-Path -Path $DocsPath -ChildPath 'Chess-Postman.json'

    function Get-CollectionJson {
        param ([string]$Name = 'Player Profile')
        '{ "info": { "name": "Chess.com API", "schema": "https://schema.getpostman.com/json/collection/v2.0.0/collection.json" }, "item": [ { "name": "Player", "item": [ { "name": "' + $Name + '", "request": { "method": "GET", "url": "https://api.chess.com/pub/player/erik" } } ] } ] }'
    }

    function New-CollectionFile {
        # Creates a small Postman collection file & returns its path
        param ([string]$FileName, [string]$Json = (Get-CollectionJson))

        $Path = Join-Path -Path $RepoPath -ChildPath $FileName
        [System.IO.File]::WriteAllText($Path, $Json)
        return $Path
    }

    # Nothing in these tests may reach the network
    Mock Invoke-RestMethod { throw 'Unexpected un-mocked request' }
    Mock Invoke-WebRequest { throw 'Unexpected un-mocked request' }

}

AfterAll {
    if ($RepoPath -and (Test-Path -Path $RepoPath)) { Remove-Item -Path $RepoPath -Recurse -Force -ErrorAction SilentlyContinue }
}

Describe "Testing the [ Get-ChessSpec ] script with [ $PesterTestName ]" -Tag @('build') {

    Context "Saving" {

        It "Saves the collection as Chess-Postman.json in the docs folder" {
            $Result = & $GetScript -ReferencePath (New-CollectionFile -FileName 'ref1.json')
            $Result.Status | Should -Be 'Created'
            $Result.Path | Should -Be $SpecPath
            $Result.Path | Should -Exist
            $Result.Requests | Should -Be 1
            $Result.Title | Should -Be 'Chess.com API'
        }

        It "Does not change a file that is identical" {
            $Before = (Get-Item -Path $SpecPath).LastWriteTimeUtc
            $Result = & $GetScript -ReferencePath (New-CollectionFile -FileName 'ref2.json')
            $Result.Status | Should -Be 'Unchanged'
            $Result.ArchivePath | Should -BeNullOrEmpty
            (Get-Item -Path $SpecPath).LastWriteTimeUtc | Should -Be $Before
        }

        It "Copies a different file to the archive before it is replaced" {
            $Original   = (Get-FileHash -Path $SpecPath).Hash
            $New        = New-CollectionFile -FileName 'ref3.json' -Json (Get-CollectionJson -Name 'Player Profile Changed')
            $Result     = & $GetScript -ReferencePath $New

            $Result.Status | Should -Be 'Replaced'
            (Get-FileHash -Path $SpecPath).Hash | Should -Be (Get-FileHash -Path $New).Hash
            $Result.ArchivePath | Should -Exist
            $Result.ArchivePath | Should -BeLike (Join-Path -Path (Join-Path -Path (Join-Path -Path $RepoPath -ChildPath 'build') -ChildPath 'Archive') -ChildPath '*')
            (Get-FileHash -Path $Result.ArchivePath).Hash | Should -Be $Original
        }

        It "Does not write anything with -WhatIf" {
            & $GetScript -ReferencePath (New-CollectionFile -FileName 'ref4.json') -FileName 'WhatIf.json' -WhatIf > $null
            (Join-Path -Path $DocsPath -ChildPath 'WhatIf.json') | Should -Not -Exist
        }

        It "Downloads the collection from the Chess.com url" {
            Mock Invoke-WebRequest { [PSCustomObject]@{ RawContentStream = [System.IO.MemoryStream]::new([System.Text.Encoding]::UTF8.GetBytes((Get-CollectionJson))) } } -ParameterFilter { $Uri -eq 'https://www.chess.com/postman/collection-dev.json' }

            $Result = & $GetScript -FileName 'Online.json'

            $Result.Status | Should -Be 'Created'
            $Result.Source | Should -Be 'https://www.chess.com/postman/collection-dev.json'
            Should -Invoke Invoke-WebRequest -Times 1 -Exactly -ParameterFilter { $Uri -eq 'https://www.chess.com/postman/collection-dev.json' -and $UserAgent -like 'Celerium.Chess-build*' }
        }

        It "Throws when the download fails" {
            { & $GetScript -Uri 'https://example.invalid/collection.json' } | Should -Throw '*Unable to download*'
        }

    }

    Context "Validation" {

        It "Throws when the reference file does not exist" {
            { & $GetScript -ReferencePath (Join-Path $RepoPath 'missing.json') } | Should -Throw '*not found*'
        }

        It "Throws when the file is not valid JSON" {
            { & $GetScript -ReferencePath (New-CollectionFile -FileName 'bad.json' -Json '{ "info": ') } | Should -Throw '*not valid JSON*'
        }

        It "Throws when an HTML page is returned instead of a collection" {
            { & $GetScript -ReferencePath (New-CollectionFile -FileName 'page.html' -Json '<html>not a collection</html>') } | Should -Throw
        }

        It "Throws when the file is not a Postman collection" {
            { & $GetScript -ReferencePath (New-CollectionFile -FileName 'openapi.json' -Json '{ "openapi": "3.0.0", "info": { "version": "1" }, "paths": {} }') } | Should -Throw '*not a Postman collection*'
        }

        It "Throws when the collection does not have any requests" {
            $Json = '{ "info": { "name": "x", "schema": "https://schema.getpostman.com/json/collection/v2.0.0/collection.json" }, "item": [ { "name": "Empty", "item": [] } ] }'
            { & $GetScript -ReferencePath (New-CollectionFile -FileName 'empty.json' -Json $Json) } | Should -Throw '*any requests*'
        }

        It "Rejects a file name that could leave the output folder" {
            { & $GetScript -ReferencePath (New-CollectionFile -FileName 'ref5.json') -FileName '..\evil.json' } | Should -Throw
        }

    }

}
