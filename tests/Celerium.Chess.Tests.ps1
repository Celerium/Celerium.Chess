<#
.NOTES
    Copyright 1990-2026 Celerium

    NAME: Celerium.Chess.Tests.ps1
    Type: PowerShell

        AUTHOR:  David Schulte
        DATE:    2023-04-1
        EMAIL:   celerium@Celerium.org
        Updated: 2026-11-14

.SYNOPSIS
    Pester tests for the Celerium.Chess module manifest file

.DESCRIPTION
    Pester tests for the Celerium.Chess module manifest file

.PARAMETER ModuleName
    The name of the local module to import

    Default value: Celerium.Chess

.PARAMETER Version
    The version of the local module to import

    If the 'buildTarget' is set to 'built' this parameter is also used to find the built module

.PARAMETER BuildTarget
    Which version of the module to run tests against

    Allowed values:
        'built', 'notBuilt'

.EXAMPLE
    Invoke-Pester -Path .\Celerium.Chess.Tests.ps1

    Runs the tests against the manifest file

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
#Requires -Modules @{ ModuleName='Pester'; ModuleVersion='6.0.0' }

#Region     [ Parameters ]

#Available in Discovery & Run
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

#EndRegion  [ Parameters ]

#Region     [ Prerequisites ]

#Available in Describe and Context but NOT It
#Can be used in [ It ] with [ -TestCases @{ VariableName = $VariableName } ]
    BeforeDiscovery {
        $PesterTestName = (Get-Item -Path $PSCommandPath).Name
    }

#Available inside It but NOT Describe or Context
    BeforeAll {

        $TestsPath = $PSScriptRoot
        while ($TestsPath -and -not (Test-Path -Path (Join-Path -Path $TestsPath -ChildPath 'TestHelper.ps1'))) { $TestsPath = Split-Path -Path $TestsPath -Parent }
        . (Join-Path -Path $TestsPath -ChildPath 'TestHelper.ps1')

        $RootPath       = Get-TestRootPath
        $ModulePath     = Get-TestModulePath -ModuleName $ModuleName -Version $Version -BuildTarget $BuildTarget
        $SourcePath     = Join-Path -Path $RootPath -ChildPath $ModuleName

        $ModulePsd1     = Join-Path -Path $ModulePath -ChildPath "$ModuleName.psd1"
        $ModulePsm1     = Join-Path -Path $ModulePath -ChildPath "$ModuleName.psm1"

        Import-TestModule -ModuleName $ModuleName -Version $Version -BuildTarget $BuildTarget

        $Module         = Get-Module -Name $ModuleName | Select-Object * -ExcludeProperty Definition
        $ModuleFiles    = Get-ChildItem -Path $ModulePath -File -Recurse

        # Every function in the source folders is expected to be exposed when the module is imported
        $SourceFiles        = @(Get-ChildItem -Path (Join-Path -Path $SourcePath -ChildPath 'Private'), (Join-Path -Path $SourcePath -ChildPath 'Public') -Filter '*.ps1' -Recurse)
        $SourceFunctions    = foreach ($File in $SourceFiles) {
                                $Ast = [System.Management.Automation.Language.Parser]::ParseFile($File.FullName, [ref]$null, [ref]$null)
                                $Ast.EndBlock.Statements | Where-Object { $_ -is [System.Management.Automation.Language.FunctionDefinitionAst] } | ForEach-Object { $_.Name }
                            }

    }

    AfterAll {
        Remove-TestModule -ModuleName $ModuleName
    }

#EndRegion  [ Prerequisites ]

Describe "Testing the [ $BuildTarget ] version of [ $ModuleName ] with [ $PesterTestName ]" {

    Context "[ $ModuleName.psd1 ] general manifest data" {

        It "Manifest [ RootModule ] has valid data" {
            $Module.RootModule | Should -Be 'Celerium.Chess.psm1'
        }

        It "Manifest [ ModuleVersion ] has valid data" {
            $Module.Version | Should -BeGreaterOrEqual $Version
        }

        It "Manifest [ GUID ] has valid data" {
            $Module.GUID | Should -Be 'c12f72f8-56a2-4638-a9cf-1986b31ad8a0'
            $Module.GUID.ToString() | Should -Match '^c12'
        }

        It "Manifest [ Author ] has valid data" {
            $Module.Author | Should -Be 'David Schulte'
        }

        It "Manifest [ CompanyName ] has valid data" {
            $Module.CompanyName | Should -Be 'Celerium'
        }

        It "Manifest [ Copyright ] has valid data" {
            $Module.Copyright | Should -Be 'https://github.com/Celerium/Celerium.Chess/blob/main/LICENSE'
        }

        It "Manifest [ Description ] is not empty" {
            $Module.Description | Should -Not -BeNullOrEmpty
        }

        It "Manifest [ PowerShellVersion ] has valid data" {
            $Module.PowerShellVersion | Should -BeGreaterOrEqual '5.1'
        }

        It "Manifest [ NestedModules ] has valid data" {
            switch ($BuildTarget) {
                'built'     { ($Module.NestedModules.Name | Measure-Object).Count | Should -Be 0 }
                'notBuilt'  { ($Module.NestedModules.Name | Measure-Object).Count | Should -Be $SourceFiles.Count }
            }
        }

        It "Manifest [ FunctionsToExport ] exposes every private & public function" {
            $Module.ExportedFunctions.Count | Should -Be $SourceFunctions.Count
            $Module.ExportedFunctions.Keys | Should -Not -Contain $null
            foreach ($Function in $SourceFunctions) {
                $Module.ExportedFunctions.Keys | Should -Contain $Function
            }
        }

        It "Manifest [ FunctionsToExport ] only lists functions that exist" {
            $Manifest = Import-PowerShellDataFile -Path $ModulePsd1
            $Manifest.FunctionsToExport.Count | Should -Be $SourceFunctions.Count
            foreach ($Function in $Manifest.FunctionsToExport) { $SourceFunctions | Should -Contain $Function }
        }

        It "Manifest [ FunctionsToExport ] does not use a wildcard" {
            $Manifest = Import-PowerShellDataFile -Path $ModulePsd1
            $Manifest.FunctionsToExport | Should -Not -Contain '*'
            $Manifest.AliasesToExport | Should -Not -Contain '*'
        }

        It "Manifest [ CmdletsToExport ] is empty" {
            ($Module.ExportedCmdlets).Count | Should -Be 0
        }

        It "Manifest [ VariablesToExport ] is empty" {
            ($Module.ExportedVariables).Count | Should -Be 0
        }

        It "Manifest [ AliasesToExport ] has valid data" {
            $Module.ExportedAliases.Keys | Should -Contain 'Set-ChessBaseUri'
            $Module.ExportedAliases.Keys | Should -Contain 'Set-ChessUserAgent'
        }

        It "Manifest [ Tags ] has valid data" {
            $Module.PrivateData.PSData.Tags | Should -Contain 'Celerium'
            $Module.PrivateData.PSData.Tags | Should -Contain 'Chess'
            ($Module.PrivateData.PSData.Tags).Count | Should -BeGreaterOrEqual 10
        }

        It "Manifest [ LicenseUri ] has valid data" {
            $Module.LicenseUri | Should -Be 'https://github.com/Celerium/Celerium.Chess/blob/main/LICENSE'
        }

        It "Manifest [ ProjectUri ] has valid data" {
            $Module.ProjectUri  | Should -Be 'https://github.com/Celerium/Celerium.Chess'
        }

        It "Manifest [ IconUri ] has valid data" {
            $Module.IconUri  | Should -Be 'https://raw.githubusercontent.com/Celerium/Celerium.Chess/refs/heads/main/.github/images/PoSHGallery_Celerium.Chess.png'
        }

        It "Manifest [ ReleaseNotes ] has valid data" {
            $Module.ReleaseNotes  | Should -Be 'https://github.com/Celerium/Celerium.Chess/blob/main/README.md'
        }

        It "Manifest [ HelpInfoUri ] is empty" {
            $Module.HelpInfoUri | Should -BeNullOrEmpty
        }

    }

    Context "[ $ModuleName.psd1 ] naming" {

        It "Every function & parameter uses PascalCase" {
            $Bad = foreach ($Command in (Get-Command -Module $ModuleName -CommandType Function)) {

                if ($Command.Name -cnotmatch '^(Get|New|Set|Remove|Add|Export|Import|Invoke)-Chess[A-Z][A-Za-z0-9]*$' -or $Command.Name -cmatch '[A-Z]{3,}') { $Command.Name }

                $Custom = $Command.Parameters.Keys | Where-Object { $_ -notin [System.Management.Automation.PSCmdlet]::CommonParameters -and $_ -notin [System.Management.Automation.PSCmdlet]::OptionalCommonParameters }
                foreach ($Parameter in $Custom) {
                    if ($Parameter -cnotmatch '^[A-Z][A-Za-z0-9]*$' -or $Parameter -cmatch '[A-Z]{3,}') { "$($Command.Name) -$Parameter" }
                }

            }
            $Bad | Should -BeNullOrEmpty
        }

    }

    Context "[ $ModuleName.psd1 ] module import test" {

        It "Module contains only PowerShell files & the Postman collection" {
            # The collection is stored in the docs folder & copied into the built module
            $Allowed = switch ($BuildTarget) {
                'built'     { @('.ps1', '.psm1', '.psd1', '.json') }
                'notBuilt'  { @('.ps1', '.psm1', '.psd1') }
            }
            ($ModuleFiles | Group-Object Extension).Name | ForEach-Object { $_ | Should -BeIn $Allowed }
        }

        It "Built module contains the Postman collection" -Skip:($BuildTarget -ne 'built') {
            @($ModuleFiles | Where-Object { $_.Name -eq 'Chess-Postman.json' }).Count | Should -Be 1
        }

        It "Module files exist" {
            $ModulePsd1 | Should -Exist
            $ModulePsm1 | Should -Exist
        }

        It "Should pass Test-ModuleManifest" {
            $ModulePsd1 | Test-ModuleManifest -ErrorAction SilentlyContinue -ErrorVariable ErrorModuleManifest
            [bool]$ErrorModuleManifest | Should -Be $false
        }

        It "Should import successfully" {
            Import-Module $ModulePsd1 -Force -ErrorAction SilentlyContinue -ErrorVariable ErrorModuleImport
            [bool]$ErrorModuleImport | Should -Be $false
        }

        It "Sets the default base URI & user agent when imported" {
            Get-ChessBaseUri | Should -Be 'https://api.chess.com'
            Get-ChessUserAgent | Should -BeLike 'Celerium.Chess/*'
        }

    }

}
