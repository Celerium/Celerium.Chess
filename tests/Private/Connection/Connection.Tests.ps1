<#
.NOTES
    Copyright 1990-2026 Celerium

    NAME: Connection.Tests.ps1
    Type: PowerShell

.SYNOPSIS
    Pester tests for the base uri & user agent functions

.DESCRIPTION
    Pester tests for Add-ChessBaseUri, Get-ChessBaseUri, Remove-ChessBaseUri,
    Add-ChessUserAgent, Get-ChessUserAgent, & Remove-ChessUserAgent

.PARAMETER ModuleName
    The name of the local module to import

.PARAMETER Version
    The version of the local module to import

.PARAMETER BuildTarget
    Which version of the module to run tests against

    Allowed values:
        'built', 'notBuilt'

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
}

BeforeAll {

    $TestsPath = $PSScriptRoot
    while ($TestsPath -and -not (Test-Path -Path (Join-Path -Path $TestsPath -ChildPath 'TestHelper.ps1'))) { $TestsPath = Split-Path -Path $TestsPath -Parent }
    . (Join-Path -Path $TestsPath -ChildPath 'TestHelper.ps1')

    Import-TestModule -ModuleName $ModuleName -Version $Version -BuildTarget $BuildTarget

    # These functions never send requests, nothing may reach the network
    Mock Invoke-WebRequest -ModuleName $ModuleName { throw 'Unexpected un-mocked request' }
    Mock Invoke-RestMethod -ModuleName $ModuleName { throw 'Unexpected un-mocked request' }

}

AfterAll {
    Remove-TestModule -ModuleName $ModuleName
}

Describe "Testing the [ $BuildTarget ] base uri functions of [ $ModuleName ] with [ $PesterTestName ]" -Tag @('private') {

    BeforeEach {
        Add-ChessBaseUri -BaseUri 'https://api.chess.com'
    }

    Context "Add-ChessBaseUri" {

        It "Sets the base uri" {
            Add-ChessBaseUri -BaseUri 'https://example.com'
            $Global:ChessModuleBaseUri | Should -Be 'https://example.com'
        }

        It "Only keeps the scheme & host" {
            Add-ChessBaseUri -BaseUri 'https://api.chess.com/pub/player/erik?a=1'
            $Global:ChessModuleBaseUri | Should -Be 'https://api.chess.com'
        }

        It "Accepts the base uri from the pipeline" {
            'https://example.com/pub' | Add-ChessBaseUri
            Get-ChessBaseUri | Should -Be 'https://example.com'
        }

        It "Has a Set- alias" {
            Set-ChessBaseUri -BaseUri 'https://example.com'
            Get-ChessBaseUri | Should -Be 'https://example.com'
        }

        It "Rejects a base uri that is not https" {
            { Add-ChessBaseUri -BaseUri 'http://api.chess.com' } | Should -Throw '*not valid*'
            Get-ChessBaseUri | Should -Be 'https://api.chess.com'
        }

        It "Rejects a base uri that is not a uri" {
            { Add-ChessBaseUri -BaseUri 'api.chess.com' } | Should -Throw '*not valid*'
        }

    }

    Context "Get-ChessBaseUri & Remove-ChessBaseUri" {

        It "Removes the base uri" {
            Remove-ChessBaseUri
            Get-Variable -Name 'ChessModuleBaseUri' -Scope Global -ErrorAction SilentlyContinue | Should -BeNullOrEmpty
        }

        It "Does not remove the base uri with -WhatIf" {
            Remove-ChessBaseUri -WhatIf
            Get-ChessBaseUri | Should -Be 'https://api.chess.com'
        }

        It "Warns when the base uri is not set" {
            Remove-ChessBaseUri
            Get-ChessBaseUri -WarningVariable Warning -WarningAction SilentlyContinue | Should -BeNullOrEmpty
            $Warning | Should -Not -BeNullOrEmpty
        }

    }

}

Describe "Testing the [ $BuildTarget ] user agent functions of [ $ModuleName ] with [ $PesterTestName ]" -Tag @('private') {

    BeforeEach {
        Add-ChessUserAgent
    }

    Context "Add-ChessUserAgent" {

        It "Creates a default user agent without contact information" {
            Get-ChessUserAgent | Should -Match '^Celerium\.Chess/\d+\.\d+\.\d+ \(PowerShell/\d+\.\d+(\.\d+)?[^;]*; (Windows|Linux|macOS)\)$'
            $Global:ChessModuleContact | Should -BeNullOrEmpty
        }

        It "Uses the version of the module" {
            Get-ChessUserAgent | Should -BeLike "Celerium.Chess/$Version *"
        }

        It "Adds the contact information" {
            Add-ChessUserAgent -Contact ' me@example.com '
            Get-ChessUserAgent | Should -Match '; contact: me@example\.com\)$'
            $Global:ChessModuleContact | Should -Be 'me@example.com'
        }

        It "Accepts the contact information from the pipeline" {
            'me@example.com' | Add-ChessUserAgent
            Get-ChessUserAgent | Should -BeLike '*contact: me@example.com*'
        }

        It "Resets to the default when no contact is used" {
            Add-ChessUserAgent -Contact 'me@example.com'
            Add-ChessUserAgent
            Get-ChessUserAgent | Should -Not -BeLike '*contact*'
        }

        It "Rejects contact information with a line break" {
            { Add-ChessUserAgent -Contact "me@example.com`r`nX-Header: 1" } | Should -Throw
        }

        It "Has a Set- alias" {
            Set-ChessUserAgent -Contact 'me@example.com'
            Get-ChessUserAgent | Should -BeLike '*contact: me@example.com*'
        }

    }

    Context "Remove-ChessUserAgent" {

        It "Removes the user agent & the contact" {
            Add-ChessUserAgent -Contact 'me@example.com'
            Remove-ChessUserAgent
            Get-Variable -Name 'ChessModuleUserAgent' -Scope Global -ErrorAction SilentlyContinue | Should -BeNullOrEmpty
            Get-Variable -Name 'ChessModuleContact' -Scope Global -ErrorAction SilentlyContinue | Should -BeNullOrEmpty
        }

        It "Warns when the user agent is not set" {
            Remove-ChessUserAgent
            Get-ChessUserAgent -WarningVariable Warning -WarningAction SilentlyContinue | Should -BeNullOrEmpty
            $Warning | Should -Not -BeNullOrEmpty
        }

    }

}
