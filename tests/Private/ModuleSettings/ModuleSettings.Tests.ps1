<#
.NOTES
    Copyright 1990-2026 Celerium

    NAME: ModuleSettings.Tests.ps1
    Type: PowerShell

.SYNOPSIS
    Pester tests for the module settings functions

.DESCRIPTION
    Pester tests for Export-ChessModuleSettings, Import-ChessModuleSettings,
    Get-ChessModuleSettings, & Remove-ChessModuleSettings

    The tests only use the TestDrive, the settings of the current user are never touched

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
    Remove-Item -Path Env:\CHESS_BASE_URI, Env:\CHESS_CONTACT -ErrorAction SilentlyContinue
    Remove-TestModule -ModuleName $ModuleName
}

Describe "Testing the [ $BuildTarget ] module settings functions of [ $ModuleName ] with [ $PesterTestName ]" -Tag @('private') {

    BeforeEach {
        $ConfigPath = Join-Path -Path $TestDrive -ChildPath ([guid]::NewGuid().Guid)
        Remove-Item -Path Env:\CHESS_BASE_URI, Env:\CHESS_CONTACT -ErrorAction SilentlyContinue
        Import-ChessModuleSettings -ChessConfigPath $ConfigPath
    }

    Context "Import-ChessModuleSettings" {

        It "Sets the defaults when there is no configuration file" {
            Get-ChessBaseUri | Should -Be 'https://api.chess.com'
            Get-ChessUserAgent | Should -BeLike 'Celerium.Chess/*'
            $Global:ChessModuleContact | Should -BeNullOrEmpty
        }

        It "Imports the values of a configuration file" {
            New-Item -Path $ConfigPath -ItemType Directory > $null
            Set-Content -Path (Join-Path -Path $ConfigPath -ChildPath 'config.psd1') -Value "@{ ChessModuleBaseUri = 'https://example.com'; ChessModuleContact = 'me@example.com' }"

            Import-ChessModuleSettings -ChessConfigPath $ConfigPath

            Get-ChessBaseUri | Should -Be 'https://example.com'
            Get-ChessUserAgent | Should -BeLike '*contact: me@example.com*'
        }

        It "Uses the environment variables before the configuration file" {
            New-Item -Path $ConfigPath -ItemType Directory > $null
            Set-Content -Path (Join-Path -Path $ConfigPath -ChildPath 'config.psd1') -Value "@{ ChessModuleBaseUri = 'https://example.com'; ChessModuleContact = 'file@example.com' }"

            $env:CHESS_BASE_URI = 'https://example.org'
            $env:CHESS_CONTACT  = 'env@example.com'
            Import-ChessModuleSettings -ChessConfigPath $ConfigPath

            Get-ChessBaseUri | Should -Be 'https://example.org'
            Get-ChessUserAgent | Should -BeLike '*contact: env@example.com*'
        }

        It "Falls back to the default base uri when the base uri is not valid" {
            $env:CHESS_BASE_URI = 'http://example.org'
            Import-ChessModuleSettings -ChessConfigPath $ConfigPath -WarningAction SilentlyContinue -WarningVariable Warning

            Get-ChessBaseUri | Should -Be 'https://api.chess.com'
            $Warning | Should -Not -BeNullOrEmpty
        }

        It "Warns when the configuration file can not be read" {
            New-Item -Path $ConfigPath -ItemType Directory > $null
            Set-Content -Path (Join-Path -Path $ConfigPath -ChildPath 'config.psd1') -Value '@{ this is not valid'

            Import-ChessModuleSettings -ChessConfigPath $ConfigPath -WarningAction SilentlyContinue -WarningVariable Warning

            $Warning | Should -Not -BeNullOrEmpty
            Get-ChessBaseUri | Should -Be 'https://api.chess.com'
        }

    }

    Context "Export-ChessModuleSettings & Get-ChessModuleSettings" {

        It "Exports the settings to a file" {
            Add-ChessBaseUri -BaseUri 'https://example.com'
            Add-ChessUserAgent -Contact "it's me@example.com"

            Export-ChessModuleSettings -ChessConfigPath $ConfigPath

            Join-Path -Path $ConfigPath -ChildPath 'config.psd1' | Should -Exist
            $Settings = Get-ChessModuleSettings -ChessConfigPath $ConfigPath
            $Settings.ChessModuleBaseUri | Should -Be 'https://example.com'
            $Settings.ChessModuleContact | Should -Be "it's me@example.com"
        }

        It "Does not contain any secrets" {
            Export-ChessModuleSettings -ChessConfigPath $ConfigPath
            (Get-Content -Path (Join-Path -Path $ConfigPath -ChildPath 'config.psd1') -Raw) | Should -Not -Match 'Secret|Key|Token'
        }

        It "Exports to a custom file name" {
            Export-ChessModuleSettings -ChessConfigPath $ConfigPath -ChessConfigFile 'MyConfig.psd1'
            Join-Path -Path $ConfigPath -ChildPath 'MyConfig.psd1' | Should -Exist
        }

        It "Does not export with -WhatIf" {
            Export-ChessModuleSettings -ChessConfigPath $ConfigPath -WhatIf
            $ConfigPath | Should -Not -Exist
        }

        It "Throws when the base uri is not set" {
            Remove-ChessBaseUri
            try     { { Export-ChessModuleSettings -ChessConfigPath $ConfigPath } | Should -Throw '*ChessModuleBaseUri*' }
            finally { Add-ChessBaseUri -BaseUri 'https://api.chess.com' }
        }

        It "Round trips the exported settings" {
            Add-ChessBaseUri -BaseUri 'https://example.com'
            Add-ChessUserAgent -Contact 'me@example.com'
            Export-ChessModuleSettings -ChessConfigPath $ConfigPath

            Add-ChessBaseUri -BaseUri 'https://api.chess.com'
            Add-ChessUserAgent
            Import-ChessModuleSettings -ChessConfigPath $ConfigPath

            Get-ChessBaseUri | Should -Be 'https://example.com'
            Get-ChessUserAgent | Should -BeLike '*contact: me@example.com*'
        }

        It "Returns nothing when there is no configuration file" {
            Get-ChessModuleSettings -ChessConfigPath $ConfigPath | Should -BeNullOrEmpty
        }

    }

    Context "Remove-ChessModuleSettings" {

        It "Removes the configuration folder" {
            Export-ChessModuleSettings -ChessConfigPath $ConfigPath
            Remove-ChessModuleSettings -ChessConfigPath $ConfigPath
            $ConfigPath | Should -Not -Exist
        }

        It "Keeps the configuration folder with -WhatIf" {
            Export-ChessModuleSettings -ChessConfigPath $ConfigPath
            Remove-ChessModuleSettings -ChessConfigPath $ConfigPath -WhatIf
            $ConfigPath | Should -Exist
        }

        It "Also removes the variables with -AndVariables" {
            Export-ChessModuleSettings -ChessConfigPath $ConfigPath
            Remove-ChessModuleSettings -ChessConfigPath $ConfigPath -AndVariables
            Get-Variable -Name 'ChessModuleBaseUri' -Scope Global -ErrorAction SilentlyContinue | Should -BeNullOrEmpty
            Get-Variable -Name 'ChessModuleUserAgent' -Scope Global -ErrorAction SilentlyContinue | Should -BeNullOrEmpty
        }

        It "Warns when the configuration folder does not exist" {
            Remove-ChessModuleSettings -ChessConfigPath $ConfigPath -WarningVariable Warning -WarningAction SilentlyContinue
            $Warning | Should -Not -BeNullOrEmpty
        }

    }

}
