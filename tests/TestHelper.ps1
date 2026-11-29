# Shared helpers for the Celerium.Chess Pester tests
# This file is dot-sourced by each test file & is not a test file itself

function Get-TestRootPath {
    # The tests folder lives directly under the repository root
    return (Split-Path -Path $PSScriptRoot -Parent)
}

function Get-TestModulePath {
    param (
        [Parameter(Mandatory = $true)]
        [string]$ModuleName,

        [Parameter(Mandatory = $true)]
        [string]$Version,

        [Parameter(Mandatory = $true)]
        [ValidateSet('built', 'notBuilt')]
        [string]$BuildTarget
    )

    $RootPath = Get-TestRootPath

    switch ($BuildTarget) {
        'built'     { return Join-Path -Path (Join-Path -Path (Join-Path -Path $RootPath -ChildPath 'build') -ChildPath $ModuleName) -ChildPath $Version }
        'notBuilt'  { return Join-Path -Path $RootPath -ChildPath $ModuleName }
    }
}

function Import-TestModule {
    <#
        Imports the module that is being tested

        Environment variables used to auto configure the module are removed during the import so that
        unit tests always start from a clean state, unless -KeepEnvironment is used
    #>
    param (
        [Parameter(Mandatory = $true)]
        [string]$ModuleName,

        [Parameter(Mandatory = $true)]
        [string]$Version,

        [Parameter(Mandatory = $true)]
        [ValidateSet('built', 'notBuilt')]
        [string]$BuildTarget,

        [switch]$KeepEnvironment
    )

    $ModulePath = Get-TestModulePath -ModuleName $ModuleName -Version $Version -BuildTarget $BuildTarget
    $ModulePsd1 = Join-Path -Path $ModulePath -ChildPath "$ModuleName.psd1"

    if (Get-Module -Name $ModuleName) { Remove-Module -Name $ModuleName -Force }

    $Saved = @{}
    if (-not $KeepEnvironment) {
        foreach ($Name in 'CHESS_BASE_URI', 'CHESS_CONTACT') {
            $Saved[$Name] = [Environment]::GetEnvironmentVariable($Name)
            [Environment]::SetEnvironmentVariable($Name, $null)
        }
    }

    try     { Import-Module -Name $ModulePsd1 -Force -ErrorAction Stop *> $null }
    finally { foreach ($Name in $Saved.Keys) { [Environment]::SetEnvironmentVariable($Name, $Saved[$Name]) } }
}

function Remove-TestModule {
    param ([string]$ModuleName)

    foreach ($Name in 'ChessModuleBaseUri', 'ChessModuleUserAgent', 'ChessModuleContact') {
        Remove-Variable -Name $Name -Scope Global -Force -ErrorAction SilentlyContinue
    }

    if (Get-Module -Name $ModuleName) { Remove-Module -Name $ModuleName -Force }
}

function Add-FakeHttpException {
    # Windows PowerShell & PowerShell Core use different exception types, this type works for both
    if (-not ('FakeHttpException' -as [type])) {
        Add-Type -TypeDefinition @'
public class FakeHttpException : System.Exception
{
    public object Response { get; set; }
    public FakeHttpException(string message) : base(message) { }
}
'@
    }
}

function Get-TestEndpointData {
    # Reads the endpoints.csv tracking file used to generate the public functions & documentation
    $CsvPath = Join-Path -Path (Join-Path -Path (Get-TestRootPath) -ChildPath 'docs') -ChildPath 'endpoints.csv'
    $Rows    = @(Import-Csv -Path $CsvPath)

    $Implemented = @($Rows | Where-Object { $_.Category -ne 'Internal' -and $_.Function } | ForEach-Object {

        # Pester only exposes the keys of hashtables as variables in -ForEach tests
        @{
            FunctionName    = $_.Function
            EndpointUri     = $_.EndpointUri
            HttpMethod      = $_.Method
            IsWrite         = $_.Method -ne 'GET'
            Source          = $_.Source
            PathPattern     = '^' + ([regex]::Escape($_.EndpointUri) -replace '\\\{[^}]+\}', '[^/]+') + '$'
            PathParameters  = ([regex]::Matches($_.EndpointUri, '\{[^}]+\}')).Count
        }
    })

    [PSCustomObject]@{
        Implemented     = $Implemented
        NotImplemented  = @($Rows | Where-Object { $_.Category -ne 'Internal' -and -not $_.Function })
        Internal        = @($Rows | Where-Object { $_.Category -eq 'Internal' })
        Rows            = $Rows
    }
}

function Get-TestCollectionPath {
    # Returns the request paths of the Postman collection that is stored in the docs folder
    $JsonPath   = Join-Path -Path (Join-Path -Path (Get-TestRootPath) -ChildPath 'docs') -ChildPath 'Chess-Postman.json'
    $Collection = [System.IO.File]::ReadAllText($JsonPath) | ConvertFrom-Json

    function Get-Request {
        param ($Items)
        foreach ($Item in $Items) {
            if ($Item.item) { Get-Request -Items $Item.item }
            else { [PSCustomObject]@{ Name = $Item.name; Method = $Item.request.method; Path = ([System.Uri]$Item.request.url).AbsolutePath } }
        }
    }

    return @(Get-Request -Items $Collection.item)
}

function Test-IsWindowsPlatform {
    return ($PSEdition -eq 'Desktop' -or $IsWindows)
}

function Get-TestParameterValue {
    # Creates a value that is valid for a function parameter
    param (
        [Parameter(Mandatory = $true)]
        [System.Management.Automation.ParameterMetadata]$Parameter
    )

    $ValidateSet    = $Parameter.Attributes | Where-Object { $_ -is [System.Management.Automation.ValidateSetAttribute] } | Select-Object -First 1
    $ValidateRange  = $Parameter.Attributes | Where-Object { $_ -is [System.Management.Automation.ValidateRangeAttribute] } | Select-Object -First 1
    $Type           = $Parameter.ParameterType

    $Value = if ($ValidateSet)                  { $ValidateSet.ValidValues[0] }
             elseif ($Parameter.Name -eq 'CountryCode') { 'DE' }
             elseif ($Type -eq [string])        { 'abc' }
             elseif ($Type -eq [int])           { if ($ValidateRange) { $ValidateRange.MinRange } else { 5 } }
             else                               { 'abc' }

    return $Value
}

function Get-TestParameterSet {
    # Creates a hashtable of values for either the mandatory parameters or every parameter that is not a switch
    param (
        [Parameter(Mandatory = $true)]
        [System.Management.Automation.CommandInfo]$Command,

        [switch]$All
    )

    $Common = [System.Management.Automation.PSCmdlet]::CommonParameters + [System.Management.Automation.PSCmdlet]::OptionalCommonParameters
    $Set    = @{}

    foreach ($Parameter in $Command.Parameters.Values) {

        if ($Parameter.Name -in $Common -or $Parameter.ParameterType -eq [switch]) { continue }

        $IsMandatory = [bool]($Parameter.ParameterSets.Values | Where-Object { $_.IsMandatory })

        if ($All -or $IsMandatory) { $Set[$Parameter.Name] = Get-TestParameterValue -Parameter $Parameter }

    }

    return $Set
}
