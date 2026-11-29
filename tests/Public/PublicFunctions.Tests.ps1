<#
.NOTES
    Copyright 1990-2026 Celerium

    NAME: PublicFunctions.Tests.ps1
    Type: PowerShell

.SYNOPSIS
    Pester tests for the public functions of the Celerium.Chess module

.DESCRIPTION
    Pester tests for every public function that is tracked in docs\endpoints.csv
    Invoke-ChessRequest is mocked, no request is sent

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

    $TestsPath = $PSScriptRoot
    while ($TestsPath -and -not (Test-Path -Path (Join-Path -Path $TestsPath -ChildPath 'TestHelper.ps1'))) { $TestsPath = Split-Path -Path $TestsPath -Parent }
    . (Join-Path -Path $TestsPath -ChildPath 'TestHelper.ps1')

    $PesterTestName = (Get-Item -Path $PSCommandPath).Name
    $Implemented    = (Get-TestEndpointData).Implemented

}

BeforeAll {

    $TestsPath = $PSScriptRoot
    while ($TestsPath -and -not (Test-Path -Path (Join-Path -Path $TestsPath -ChildPath 'TestHelper.ps1'))) { $TestsPath = Split-Path -Path $TestsPath -Parent }
    . (Join-Path -Path $TestsPath -ChildPath 'TestHelper.ps1')

    Import-TestModule -ModuleName $ModuleName -Version $Version -BuildTarget $BuildTarget

    Mock Invoke-ChessRequest -ModuleName $ModuleName { }
    Mock Invoke-WebRequest -ModuleName $ModuleName { throw 'Unexpected un-mocked request' }
    Mock Invoke-RestMethod -ModuleName $ModuleName { throw 'Unexpected un-mocked request' }

    $ModulePath     = Get-TestModulePath -ModuleName $ModuleName -Version $Version -BuildTarget $BuildTarget
    $EndpointData   = Get-TestEndpointData
    $Collection     = Get-TestCollectionPath

}

AfterAll {
    Remove-TestModule -ModuleName $ModuleName
}

Describe "Testing the [ $BuildTarget ] public functions of [ $ModuleName ] with [ $PesterTestName ]" -Tag @('public') {

    Context "[ endpoints.csv ] tracking" {

        It "Has a function for every endpoint" {
            $EndpointData.NotImplemented.Count | Should -Be 0
            $EndpointData.Implemented.Count | Should -BeGreaterOrEqual $Collection.Count
        }

        It "Tracks every request of [ Chess-Postman.json ]" {
            foreach ($Request in $Collection) {
                $Rows = @($EndpointData.Implemented | Where-Object { $_.Source -eq 'Chess-Postman.json' -and $_.HttpMethod -eq $Request.Method -and $Request.Path -match $_.PathPattern })
                $Rows.Count | Should -Be 1 -Because "[ $($Request.Method) $($Request.Path) ] ($($Request.Name)) should be tracked by exactly one function"
            }
        }

        It "Only tracks [ Chess-Postman.json ] requests with the source [ Chess-Postman.json ]" {
            @($EndpointData.Implemented | Where-Object { $_.Source -eq 'Chess-Postman.json' }).Count | Should -Be $Collection.Count
        }

        It "Exports a function for every tracked function" {
            $Exported = (Get-Module -Name $ModuleName).ExportedFunctions.Keys
            foreach ($Function in ($EndpointData.Implemented.FunctionName | Select-Object -Unique)) { $Exported | Should -Contain $Function }
        }

        It "Tracks every other exported function as Internal" {
            $Tracked = $EndpointData.Implemented.FunctionName
            $Other = (Get-Module -Name $ModuleName).ExportedFunctions.Keys | Where-Object { $_ -notin $Tracked }
            foreach ($Function in $Other) { $EndpointData.Internal.Function | Should -Contain $Function }
        }

        It "Uses Get- for GET, New- for POST, Set- for PUT\PATCH, & Remove- for DELETE" {
            $Bad = $EndpointData.Rows | Where-Object { $_.Category -ne 'Internal' -and $_.Function -and -not (
                ($_.Method -eq 'GET' -and $_.Function -like 'Get-Chess*') -or
                ($_.Method -eq 'POST' -and $_.Function -like 'New-Chess*') -or
                ($_.Method -in 'PUT', 'PATCH' -and $_.Function -like 'Set-Chess*') -or
                ($_.Method -eq 'DELETE' -and $_.Function -like 'Remove-Chess*')
            ) }
            $Bad | Should -BeNullOrEmpty
        }

    }

    Context "[ <functionName> ] <httpMethod> <endpointUri>" -ForEach $Implemented {

        It "[ <functionName> ] is exported by the module" {
            Get-Command -Name $FunctionName -Module $ModuleName -ErrorAction SilentlyContinue | Should -Not -BeNullOrEmpty
        }

        It "[ <functionName> ] calls the endpoint with the expected request" {
            $Command    = Get-Command -Name $FunctionName -Module $ModuleName
            $Parameters = Get-TestParameterSet -Command $Command
            if ($IsWrite) { $Parameters.Confirm = $false }

            & $FunctionName @Parameters > $null

            Should -Invoke Invoke-ChessRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter {
                $Method -eq $HttpMethod -and $ResourceUri -match $PathPattern -and $ResourceUri -notmatch '[{}]'
            }
        }

        It "[ <functionName> ] has one parameter for every path parameter" {
            $Command    = Get-Command -Name $FunctionName -Module $ModuleName
            $Custom     = @($Command.Parameters.Keys | Where-Object { $_ -notin [System.Management.Automation.PSCmdlet]::CommonParameters -and $_ -notin [System.Management.Automation.PSCmdlet]::OptionalCommonParameters -and $_ -ne 'Data' })
            $Custom.Count | Should -Be $PathParameters
        }

        It "[ <functionName> ] does not send anything with -WhatIf" -Skip:(-not $IsWrite) {
            $Command    = Get-Command -Name $FunctionName -Module $ModuleName
            $Parameters = Get-TestParameterSet -Command $Command

            & $FunctionName @Parameters -WhatIf > $null

            Should -Invoke Invoke-ChessRequest -ModuleName $ModuleName -Times 0 -Exactly
        }

    }

    Context "[ $ModuleName ] behavior" {

        It "Sends the username in lower case" {
            Get-ChessPlayerProfile -Username 'ErIk' > $null
            Should -Invoke Invoke-ChessRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $ResourceUri -ceq '/pub/player/erik' }
        }

        It "Sends the title & country code in upper case" {
            Get-ChessTitledPlayers -Title 'gm' > $null
            Get-ChessCountry -CountryCode 'de' > $null
            Should -Invoke Invoke-ChessRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $ResourceUri -ceq '/pub/titled/GM' }
            Should -Invoke Invoke-ChessRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $ResourceUri -ceq '/pub/country/DE' }
        }

        It "Sends the month with 2 digits" {
            Get-ChessPlayerGameMonthlyArchive -Username 'erik' -Year 2014 -Month 1 > $null
            Get-ChessPlayerGameArchivePgn -Username 'erik' -Year 2014 -Month 12 > $null
            Should -Invoke Invoke-ChessRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $ResourceUri -eq '/pub/player/erik/games/2014/01' }
            Should -Invoke Invoke-ChessRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $ResourceUri -eq '/pub/player/erik/games/2014/12/pgn' }
        }

        It "Uses an increment of 0 for live games by default" {
            Get-ChessPlayerLiveGamesByTimeControl -Username 'erik' -BaseTime 600 > $null
            Get-ChessPlayerLiveGamesByTimeControl -Username 'erik' -BaseTime 180 -Increment 2 > $null
            Should -Invoke Invoke-ChessRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $ResourceUri -eq '/pub/player/erik/games/live/600/0' }
            Should -Invoke Invoke-ChessRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $ResourceUri -eq '/pub/player/erik/games/live/180/2' }
        }

        It "Supports ids that start with a dash" {
            Get-ChessTournamentRoundGroupInformation -TournamentId '-33rd-chesscom-quick-knockouts-1401-1600' -Round 1 -Group 2 > $null
            Should -Invoke Invoke-ChessRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $ResourceUri -eq '/pub/tournament/-33rd-chesscom-quick-knockouts-1401-1600/1/2' }
        }

        It "Sends the live team match endpoints to a different path than the daily team match endpoints" {
            Get-ChessLiveTeamMatchBoardInformation -MatchId 53 -Board 1 > $null
            Get-ChessTeamMatchBoardInformation -MatchId 53 -Board 1 > $null
            Should -Invoke Invoke-ChessRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $ResourceUri -eq '/pub/match/live/53/1' }
            Should -Invoke Invoke-ChessRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $ResourceUri -eq '/pub/match/53/1' }
        }

        It "Accepts the path parameter from the pipeline" {
            'erik', 'hikaru' | Get-ChessPlayerProfile > $null
            Should -Invoke Invoke-ChessRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $ResourceUri -eq '/pub/player/erik' }
            Should -Invoke Invoke-ChessRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $ResourceUri -eq '/pub/player/hikaru' }
        }

        It "Accepts the path parameter from the pipeline by property name" {
            [PSCustomObject]@{ Username = 'erik'; Year = 2014; Month = 3 } | Get-ChessPlayerGameMonthlyArchive > $null
            Should -Invoke Invoke-ChessRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $ResourceUri -eq '/pub/player/erik/games/2014/03' }
        }

        It "Does not accept a value that could change the path" {
            { Get-ChessPlayerProfile -Username 'erik/stats' } | Should -Throw
            { Get-ChessPlayerProfile -Username '../erik' } | Should -Throw
            { Get-ChessClubProfile -ClubId 'club?a=1' } | Should -Throw
            Should -Invoke Invoke-ChessRequest -ModuleName $ModuleName -Times 0 -Exactly
        }

        It "Does not accept values that are out of range" {
            { Get-ChessPlayerGameMonthlyArchive -Username 'erik' -Year 2014 -Month 13 } | Should -Throw
            { Get-ChessPlayerGameMonthlyArchive -Username 'erik' -Year 14 -Month 1 } | Should -Throw
            { Get-ChessCountry -CountryCode 'DEU' } | Should -Throw
            { Get-ChessTitledPlayers -Title 'XX' } | Should -Throw
            Should -Invoke Invoke-ChessRequest -ModuleName $ModuleName -Times 0 -Exactly
        }

        It "Saves the request parameters in a global variable" {
            Get-ChessPlayerProfile -Username 'erik' > $null
            $Global:Get_ChessPlayerProfile_Parameters.ResourceUri | Should -Be '/pub/player/erik'
        }

    }

    Context "[ $ModuleName ] read & write functions" {

        BeforeAll {
            $WriteNames     = @($EndpointData.Implemented | Where-Object { $_.IsWrite } | ForEach-Object { $_.FunctionName } | Select-Object -Unique)
            $ReadNames      = @($EndpointData.Implemented | Where-Object { -not $_.IsWrite } | ForEach-Object { $_.FunctionName } | Select-Object -Unique)
        }

        It "Every write function asks for confirmation (SupportsShouldProcess & ConfirmImpact High)" {
            $Bad = foreach ($Name in $WriteNames) {
                $Binding = (Get-Command -Name $Name -Module $ModuleName).ScriptBlock.Attributes | Where-Object { $_ -is [System.Management.Automation.CmdletBindingAttribute] }
                if (-not $Binding.SupportsShouldProcess -or $Binding.ConfirmImpact -ne 'High') { $Name }
            }
            $Bad | Should -BeNullOrEmpty
        }

        It "Every write function uses ShouldProcess before it sends a request" {
            $Bad = foreach ($Name in $WriteNames) {
                $Definition = (Get-Command -Name $Name -Module $ModuleName).Definition
                $Should = $Definition.IndexOf('$PSCmdlet.ShouldProcess(')
                $Send   = $Definition.IndexOf('Invoke-ChessRequest @InvokeParams')
                if ($Should -lt 0 -or $Send -lt $Should) { $Name }
            }
            $Bad | Should -BeNullOrEmpty
        }

        It "Every read function only sends GET requests" {
            $Bad = foreach ($Name in $ReadNames) {
                $Definition = (Get-Command -Name $Name -Module $ModuleName).Definition
                if ($Definition -notmatch "Method\s*=\s*'GET'" -or $Definition -match 'ShouldProcess') { $Name }
            }
            $Bad | Should -BeNullOrEmpty
        }

    }

}

Describe "Testing that only one function sends requests with [ $PesterTestName ]" -Tag @('public', 'writeSafety') {

    BeforeAll {

        $RootPath   = Get-TestRootPath
        $Scripts    = @(Get-ChildItem -Path (Join-Path -Path $RootPath -ChildPath 'examples') -Filter '*.ps1' -File) + @(Get-ChildItem -Path (Join-Path -Path (Join-Path -Path $RootPath -ChildPath 'tests') -ChildPath 'Live') -Filter '*.ps1' -File)

        $ModuleFiles = @(Get-ChildItem -Path $ModulePath -Include '*.ps1', '*.psm1' -Recurse)

    }

    It "The example scripts & the live tests do not call a write function or the request function" {
        $Scripts.Count | Should -BeGreaterThan 2
        $Forbidden = @($EndpointData.Implemented | Where-Object { $_.IsWrite } | ForEach-Object { $_.FunctionName }) + 'Invoke-ChessRequest'
        $Calls = foreach ($Script in $Scripts) {
            $Ast = [System.Management.Automation.Language.Parser]::ParseFile($Script.FullName, [ref]$null, [ref]$null)
            $Ast.FindAll({ param($Node) $Node -is [System.Management.Automation.Language.CommandAst] }, $true) | ForEach-Object { $_.GetCommandName() } | Where-Object { $_ -in $Forbidden }
        }
        $Calls | Should -BeNullOrEmpty
    }

    It "Only the request function calls the web cmdlets" {
        $Callers = foreach ($File in $ModuleFiles) {
            $Ast = [System.Management.Automation.Language.Parser]::ParseFile($File.FullName, [ref]$null, [ref]$null)
            $Calls = $Ast.FindAll({ param($Node) $Node -is [System.Management.Automation.Language.CommandAst] -and $Node.GetCommandName() -in 'Invoke-WebRequest', 'Invoke-RestMethod', 'Invoke-Expression', 'iex' }, $true)
            if ($Calls) { $File.Name }
        }

        if ($BuildTarget -eq 'built') { $Callers | Should -Be "$ModuleName.psm1" }
        else { $Callers | Should -Be 'Invoke-ChessRequest.ps1' }
    }

}
