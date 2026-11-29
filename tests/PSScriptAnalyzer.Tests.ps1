<#
.NOTES
    Copyright 1990-2026 Celerium

    NAME: PSScriptAnalyzer.Tests.ps1
    Type: PowerShell

        AUTHOR:  David Schulte
        DATE:    2023-04-1
        EMAIL:   celerium@Celerium.org
        Updated: 2026-11-14

.SYNOPSIS
    Pester tests that run PSScriptAnalyzer against the Celerium.Chess module

.DESCRIPTION
    Pester tests that run PSScriptAnalyzer against every PowerShell file of the Celerium.Chess module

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
    Invoke-Pester -Path .\PSScriptAnalyzer.Tests.ps1

    Runs PSScriptAnalyzer against the module files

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

    BeforeDiscovery {

        $TestsPath = $PSScriptRoot
        while ($TestsPath -and -not (Test-Path -Path (Join-Path -Path $TestsPath -ChildPath 'TestHelper.ps1'))) { $TestsPath = Split-Path -Path $TestsPath -Parent }
        . (Join-Path -Path $TestsPath -ChildPath 'TestHelper.ps1')

        $PesterTestName = (Get-Item -Path $PSCommandPath).Name
        $ModulePath = Get-TestModulePath -ModuleName $ModuleName -Version $Version -BuildTarget $BuildTarget

        $ModuleFiles = @(Get-ChildItem -Path $ModulePath -Include *.ps1, *.psm1, *.psd1 -Recurse | ForEach-Object {
            # Pester only exposes the keys of hashtables as variables in -ForEach tests
            @{ Name = $_.Name; FullName = $_.FullName }
        })

    }

    BeforeAll {

        $TestsPath = $PSScriptRoot
        while ($TestsPath -and -not (Test-Path -Path (Join-Path -Path $TestsPath -ChildPath 'TestHelper.ps1'))) { $TestsPath = Split-Path -Path $TestsPath -Parent }
        . (Join-Path -Path $TestsPath -ChildPath 'TestHelper.ps1')

        $ModulePath = Get-TestModulePath -ModuleName $ModuleName -Version $Version -BuildTarget $BuildTarget

        $AnalyzerParams = @{
            Path        = $ModulePath
            Recurse     = $true
            ExcludeRule = 'PSUseSingularNouns'
            Severity    = 'Warning', 'Error'
        }
        $AnalyzerResults = @(Invoke-ScriptAnalyzer @AnalyzerParams)

    }

#EndRegion  [ Prerequisites ]

Describe "Testing the [ $BuildTarget ] version of [ $ModuleName ] with [ $PesterTestName ]" {

    Context "[ $ModuleName ] module PSScriptAnalyzer tests" {

        It "Should have no findings in [ <Name> ]" -ForEach $ModuleFiles {

            $FileResults = @($AnalyzerResults | Where-Object { $_.ScriptPath -eq $FullName })

            $Summary = ($FileResults | ForEach-Object { "$($_.RuleName) (line $($_.Line)): $($_.Message)" }) -join "`n"
            $FileResults.Count | Should -Be 0 -Because "PSScriptAnalyzer found:`n$Summary"

        }

    }

}
