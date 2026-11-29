<#
.NOTES
    Copyright 1990-2026 Celerium

    NAME: Invoke-ChessRequest.Tests.ps1
    Type: PowerShell

.SYNOPSIS
    Pester tests for Invoke-ChessRequest

.DESCRIPTION
    Pester tests for Invoke-ChessRequest. Invoke-WebRequest is mocked, no request is sent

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

    Add-FakeHttpException

    Import-TestModule -ModuleName $ModuleName -Version $Version -BuildTarget $BuildTarget

    # The functions below create the code of a mock because a mock can not use variables of the test
    function Get-ResponseCode {
        param ([string]$Body, [string]$ContentType = 'application/json; charset=utf-8')
        $Escaped = $Body -replace "'", "''"
        "[PSCustomObject]@{ RawContentStream = [System.IO.MemoryStream]::new([System.Text.Encoding]::UTF8.GetBytes('$Escaped')); Headers = @{ 'Content-Type' = '$ContentType' } }"
    }

    function Get-ErrorCode {
        param ([int]$StatusCode, [string]$Body = '', [hashtable]$ResponseHeaders = @{})
        $Escaped = $Body -replace "'", "''"
        $Headers = ($ResponseHeaders.Keys | ForEach-Object { "'$_' = '$($ResponseHeaders[$_])'" }) -join '; '
@"
`$Exception = [FakeHttpException]::new('http error')
`$Exception.Response = [PSCustomObject]@{ StatusCode = $StatusCode; Headers = @{ $Headers } }
`$ErrorRecord = [System.Management.Automation.ErrorRecord]::new(`$Exception, 'HttpError', [System.Management.Automation.ErrorCategory]::InvalidOperation, `$null)
if ('$Escaped') { `$ErrorRecord.ErrorDetails = [System.Management.Automation.ErrorDetails]::new('$Escaped') }
throw `$ErrorRecord
"@
    }

    function Get-ResponseMock { [scriptblock]::Create((Get-ResponseCode @args)) }
    function Get-ErrorMock    { [scriptblock]::Create((Get-ErrorCode @args)) }

    # Fallback mocks, every test mocks the request it expects & nothing may reach the network
    Mock Invoke-WebRequest -ModuleName $ModuleName { throw 'Unexpected un-mocked request' }
    Mock Invoke-RestMethod -ModuleName $ModuleName { throw 'Unexpected un-mocked request' }

    Mock Start-Sleep -ModuleName $ModuleName { }

}

AfterAll {
    Remove-Variable -Name 'ChessTestCalls' -Scope Global -Force -ErrorAction SilentlyContinue
    Remove-TestModule -ModuleName $ModuleName
}

Describe "Testing the [ $BuildTarget ] version of Invoke-ChessRequest in [ $ModuleName ] with [ $PesterTestName ]" -Tag @('private') {

    Context "Requests" {

        BeforeEach {
            Mock Invoke-WebRequest -ModuleName $ModuleName (Get-ResponseMock -Body '{"username":"erik","player_id":41}')
        }

        It "Sends a GET request to the base uri with the user agent & accept header" {
            Invoke-ChessRequest -ResourceUri '/pub/player/erik' > $null
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter {
                $Method -eq 'GET' -and $Uri -eq 'https://api.chess.com/pub/player/erik' -and $UserAgent -like 'Celerium.Chess/*' -and $Headers['Accept'] -like 'application/json*'
            }
        }

        It "Adds a missing slash to the resource uri" {
            Invoke-ChessRequest -ResourceUri 'pub/player/erik' > $null
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $Uri -eq 'https://api.chess.com/pub/player/erik' }
        }

        It "Uses the configured base uri" {
            Add-ChessBaseUri -BaseUri 'https://example.com'
            try {
                Invoke-ChessRequest -ResourceUri '/pub/player/erik' > $null
                Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $Uri -eq 'https://example.com/pub/player/erik' }
            }
            finally { Add-ChessBaseUri -BaseUri 'https://api.chess.com' }
        }

        It "Sends the configured contact information in the user agent" {
            Add-ChessUserAgent -Contact 'me@example.com'
            try {
                Invoke-ChessRequest -ResourceUri '/pub/player/erik' > $null
                Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $UserAgent -like '*contact: me@example.com*' }
            }
            finally { Add-ChessUserAgent }
        }

        It "Adds custom headers" {
            Invoke-ChessRequest -ResourceUri '/pub/player/erik' -Headers @{ 'If-None-Match' = 'abc' } > $null
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $Headers['If-None-Match'] -eq 'abc' -and $Headers['Accept'] }
        }

        It "Saves the request parameters in a global variable" {
            Invoke-ChessRequest -ResourceUri '/pub/player/erik' > $null
            $Global:Invoke_ChessRequest_Parameters.Uri | Should -Be 'https://api.chess.com/pub/player/erik'
        }

        It "Sends a request body as JSON" {
            Invoke-ChessRequest -Method POST -ResourceUri '/pub/example' -Data @{ a = 1 } > $null
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $Method -eq 'POST' -and $Body -eq '{"a":1}' -and $ContentType -like 'application/json*' }
        }

        It "Throws when the base uri is not set" {
            Remove-ChessBaseUri
            try     { { Invoke-ChessRequest -ResourceUri '/pub/player/erik' } | Should -Throw '*Add-ChessBaseUri*' }
            finally { Add-ChessBaseUri -BaseUri 'https://api.chess.com' }
        }

    }

    Context "Responses" {

        It "Returns a JSON response as an object" {
            Mock Invoke-WebRequest -ModuleName $ModuleName (Get-ResponseMock -Body '{"username":"erik","player_id":41,"clubs":["a","b"]}')
            $Result = Invoke-ChessRequest -ResourceUri '/pub/player/erik'
            $Result.username | Should -Be 'erik'
            $Result.player_id | Should -Be 41
            $Result.clubs.Count | Should -Be 2
        }

        It "Returns a JSON response without a content type as an object" {
            Mock Invoke-WebRequest -ModuleName $ModuleName { [PSCustomObject]@{ RawContentStream = [System.IO.MemoryStream]::new([System.Text.Encoding]::UTF8.GetBytes('{"a":1}')); Headers = @{} } }
            (Invoke-ChessRequest -ResourceUri '/pub/player/erik').a | Should -Be 1
        }

        It "Returns PGN text as a string even though it starts with a [ character" {
            $Pgn = "[Event `"Live Chess`"]`n[White `"erik`"]`n`n1. e4 e5 1-0"
            Mock Invoke-WebRequest -ModuleName $ModuleName (Get-ResponseMock -Body $Pgn -ContentType 'application/vnd.chess-pgn; charset=utf-8')
            $Result = Invoke-ChessRequest -ResourceUri '/pub/player/erik/games/2014/01/pgn'
            $Result | Should -BeOfType [string]
            $Result | Should -BeLike '[[]Event*'
        }

        It "Returns an empty object for an empty JSON response" {
            Mock Invoke-WebRequest -ModuleName $ModuleName (Get-ResponseMock -Body '')
            (Invoke-ChessRequest -ResourceUri '/pub/player/erik') | Should -BeOfType [PSCustomObject]
        }

        It "Keeps non ASCII characters" {
            Mock Invoke-WebRequest -ModuleName $ModuleName (Get-ResponseMock -Body ('{"name":"Ren' + [char]0x00E9 + '"}'))
            (Invoke-ChessRequest -ResourceUri '/pub/player/erik').name | Should -Be ('Ren' + [char]0x00E9)
        }

        It "Converts a response that is larger than 2MB" {
            $Games = 1..20000 | ForEach-Object { '{"url":"https://www.chess.com/game/live/' + $_ + '","pgn":"' + ('x' * 100) + '"}' }
            Mock Invoke-WebRequest -ModuleName $ModuleName (Get-ResponseMock -Body ('{"games":[' + ($Games -join ',') + ']}'))
            $Result = Invoke-ChessRequest -ResourceUri '/pub/player/erik/games/2014/01'
            $Result.games.Count | Should -Be 20000
            $Result.games[19999].url | Should -Be 'https://www.chess.com/game/live/20000'
        }

    }

    Context "Errors" {

        It "Throws the API message for a 404 without retrying" {
            Mock Invoke-WebRequest -ModuleName $ModuleName (Get-ErrorMock -StatusCode 404 -Body '{"code":0,"message":"User nobody not found."}')
            { Invoke-ChessRequest -ResourceUri '/pub/player/nobody' } | Should -Throw '*404*not found*nobody*'
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly
            Should -Invoke Start-Sleep -ModuleName $ModuleName -Times 0 -Exactly
        }

        It "Throws a gone message for a 410" {
            Mock Invoke-WebRequest -ModuleName $ModuleName (Get-ErrorMock -StatusCode 410)
            { Invoke-ChessRequest -ResourceUri '/pub/player/erik' } | Should -Throw '*410*Gone*'
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly
        }

        It "Retries a 429 & honors the Retry-After header" {
            $Global:ChessTestCalls = 0
            $Code = "`$Global:ChessTestCalls++`nif (`$Global:ChessTestCalls -eq 1) {`n$(Get-ErrorCode -StatusCode 429 -ResponseHeaders @{ 'Retry-After' = '7' })`n}`nelse { $(Get-ResponseCode -Body '{"a":1}') }"
            Mock Invoke-WebRequest -ModuleName $ModuleName ([scriptblock]::Create($Code))

            (Invoke-ChessRequest -ResourceUri '/pub/player/erik' -WarningAction SilentlyContinue).a | Should -Be 1
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 2 -Exactly
            Should -Invoke Start-Sleep -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $Seconds -eq 7 }
        }

        It "Stops retrying a 429 after 3 attempts" {
            Mock Invoke-WebRequest -ModuleName $ModuleName (Get-ErrorMock -StatusCode 429)
            { Invoke-ChessRequest -ResourceUri '/pub/player/erik' -WarningAction SilentlyContinue } | Should -Throw '*Maximum retry attempts*'
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 3 -Exactly
        }

        It "Retries a request that did not get a response" {
            Mock Invoke-WebRequest -ModuleName $ModuleName { throw 'The remote name could not be resolved' }
            { Invoke-ChessRequest -ResourceUri '/pub/player/erik' -WarningAction SilentlyContinue } | Should -Throw '*Maximum retry attempts*'
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 3 -Exactly
        }

        It "Never retries a request that is not a GET request" {
            Mock Invoke-WebRequest -ModuleName $ModuleName (Get-ErrorMock -StatusCode 503)
            { Invoke-ChessRequest -Method POST -ResourceUri '/pub/example' -Data @{ a = 1 } } | Should -Throw '*503*'
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly
        }

    }

}
