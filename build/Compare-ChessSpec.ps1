<#
.NOTES
    Copyright 1990-2027 Celerium

    NAME: Compare-ChessSpec.ps1
    Type: PowerShell

        AUTHOR:  David Schulte
        DATE:    2026-11-22
        EMAIL:   celerium@Celerium.org

    TODO:

.SYNOPSIS
    Compares the local Chess.com Postman collection with the online version

.DESCRIPTION
    The Compare-ChessSpec.ps1 script downloads the Postman collection that Chess.com publishes for its
    published data API (https://www.chess.com/postman/collection-dev.json) and compares it with the local
    copy that is used to generate the public functions (docs\Chess-Postman.json)

    Chess.com does not publish an OpenAPI spec, the Postman collection is the spec of this module

    The script reports the requests (method & path) that were added, removed, or changed. A request is
    changed when its name, folder, description, or request definition is different. The name & folder of a
    request are used for the function name & category, so a changed name also changes a function name

    Added requests that are already listed in build\AdditionalEndpoints.json are reported as well, remove them
    from that file before New-PublicFunctions.ps1 is run so that the function is not generated twice

    Nothing is changed unless -UpdateLocal is used. With -UpdateLocal the local collection is replaced by the
    online collection & the old local collection is first copied to build\Archive\<date> so nothing is lost.
    After an update run New-PublicFunctions.ps1 to regenerate the functions

    The collections are compared by their content, so a collection that only differs in formatting or
    property order is reported as identical

    The script works on Windows PowerShell 5.1, PowerShell 7+, Linux, & macOS

.PARAMETER LocalPath
    Path to the local Postman collection

    Default value: docs\Chess-Postman.json

.PARAMETER Uri
    Url of the online Postman collection

    Default value: https://www.chess.com/postman/collection-dev.json

.PARAMETER ReferencePath
    Compares the local collection with another collection file (JSON) instead of the online collection

.PARAMETER AdditionalJsonSpec
    Path to the collection of the additional documented endpoints

    Default value: build\AdditionalEndpoints.json

.PARAMETER UpdateLocal
    Replaces the local collection with the online collection when they are different

    The previous local collection is copied to build\Archive\<date> first

.PARAMETER FailOnDifference
    Throws an error when the collections are different so that a CI workflow or scheduled task fails

.EXAMPLE
    .\Compare-ChessSpec.ps1

    Compares the local collection with the online collection & returns the differences

.EXAMPLE
    .\Compare-ChessSpec.ps1 -ReferencePath .\collection-dev.json -Verbose

    Compares the local collection with a local copy of the collection & shows the progress

.EXAMPLE
    .\Compare-ChessSpec.ps1 -UpdateLocal

    Replaces the local collection with the online collection when they are different

.EXAMPLE
    .\Compare-ChessSpec.ps1 -FailOnDifference

    Throws an error (non zero exit code) when the collections are different

.INPUTS
    N/A

.OUTPUTS
    PSCustomObject

.LINK
    https://celerium.org

#>

<############################################################################################
                                        Code
############################################################################################>
#Requires -Version 5.1

#Region     [ Parameters ]

[CmdletBinding(DefaultParameterSetName = 'Online', SupportsShouldProcess = $true)]
    param (
        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string]$LocalPath,

        [Parameter(Mandatory = $false, ParameterSetName = 'Online')]
        [ValidateNotNullOrEmpty()]
        [string]$Uri = 'https://www.chess.com/postman/collection-dev.json',

        [Parameter(Mandatory = $true, ParameterSetName = 'File')]
        [ValidateNotNullOrEmpty()]
        [string]$ReferencePath,

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string]$AdditionalJsonSpec,

        [Parameter(Mandatory = $false)]
        [switch]$UpdateLocal,

        [Parameter(Mandatory = $false)]
        [switch]$FailOnDifference
    )

#EndRegion  [ Parameters ]

Write-Verbose ''
Write-Verbose "START - $(Get-Date -Format yyyy-MM-dd-HH:mm)"
Write-Verbose ''

$StartDate = Get-Date

#Region     [ Prerequisites ]

$RootPath = Split-Path -Path $PSScriptRoot -Parent

if (-not $LocalPath)            { $LocalPath = Join-Path -Path (Join-Path -Path $RootPath -ChildPath 'docs') -ChildPath 'Chess-Postman.json' }
if (-not $AdditionalJsonSpec)   { $AdditionalJsonSpec = Join-Path -Path $PSScriptRoot -ChildPath 'AdditionalEndpoints.json' }

if (-not (Test-Path -Path $LocalPath -PathType Leaf)) { throw "The local collection was not found at [ $LocalPath ]" }

#EndRegion  [ Prerequisites ]

#Region     [ Helper Functions ]

function ConvertTo-CanonicalJson {
    # Creates a JSON string where the properties of every object are sorted so that the order of the properties does not matter
    param ($Value)

    if ($null -eq $Value) { return 'null' }
    if ($Value -is [string]) { return (ConvertTo-Json -InputObject $Value -Compress) }
    if ($Value -is [bool]) { return $Value.ToString().ToLowerInvariant() }
    if ($Value -is [System.ValueType]) { return [string]::Format([System.Globalization.CultureInfo]::InvariantCulture, '{0}', $Value) }

    if ($Value -is [System.Management.Automation.PSCustomObject]) {

        $Names = [string[]]@($Value.PSObject.Properties | ForEach-Object { $_.Name })
        [System.Array]::Sort($Names, [System.StringComparer]::Ordinal)

        $Pairs = foreach ($Name in $Names) { (ConvertTo-Json -InputObject $Name -Compress) + ':' + (ConvertTo-CanonicalJson -Value $Value.$Name) }
        return '{' + ($Pairs -join ',') + '}'

    }

    if ($Value -is [System.Collections.IEnumerable]) {
        $Items = foreach ($Item in $Value) { ConvertTo-CanonicalJson -Value $Item }
        return '[' + (@($Items) -join ',') + ']'
    }

    return (ConvertTo-Json -InputObject ([string]$Value) -Compress)
}

function ConvertFrom-CollectionByte {
    # Returns the collection object, the Chess.com collection is only published as JSON
    param ([byte[]]$Bytes, [string]$Source)

    $Text = [System.Text.Encoding]::UTF8.GetString($Bytes).TrimStart([char]0xFEFF)

    try { $Collection = $Text | ConvertFrom-Json -ErrorAction Stop }
    catch { throw "The collection from [ $Source ] is not valid JSON - $($_.Exception.Message)" }

    if ("$($Collection.info.schema)" -notmatch 'getpostman\.com') { throw "The file from [ $Source ] is not a Postman collection, it does not have a Postman info.schema value" }

    return $Collection
}

function Get-StringHash {
    param ([string]$Text)

    $Sha = [System.Security.Cryptography.SHA256]::Create()
    try { return [System.BitConverter]::ToString($Sha.ComputeHash([System.Text.Encoding]::UTF8.GetBytes($Text))) -replace '-', '' }
    finally { $Sha.Dispose() }
}

function Get-CollectionIndex {
    # Creates a lookup of every request (METHOD /path) with the hash of its definition, folders can be nested
    param ($Items, [string]$Folder = '', [hashtable]$Index = @{})

    foreach ($Item in @($Items)) {

        if ($Item.PSObject.Properties['item']) {
            $Name = if ($Folder) { $Folder } else { "$($Item.name)" }
            $null = Get-CollectionIndex -Items $Item.item -Folder $Name -Index $Index
            continue
        }

        if (-not $Item.PSObject.Properties['request']) { continue }

        $Url    = if ($Item.request.url -is [string]) { $Item.request.url } else { "$($Item.request.url.raw)" }
        $Path   = $Url
        $Parsed = $null
        if ([System.Uri]::TryCreate($Url, [System.UriKind]::Absolute, [ref]$Parsed)) { $Path = $Parsed.AbsolutePath.TrimEnd('/') }

        $Key = "$("$($Item.request.method)".ToUpperInvariant()) $Path"

        $Definition = [PSCustomObject]@{
            folder      = $Folder
            name        = "$($Item.name)"
            description = if ($Item.PSObject.Properties['description']) { $Item.description } else { $null }
            request     = $Item.request
        }

        $Index[$Key] = [PSCustomObject]@{ Hash = (Get-StringHash -Text (ConvertTo-CanonicalJson -Value $Definition)); Definition = $Definition }

    }

    return $Index
}

function Get-ChangedProperty {
    # Lists which parts of a request (folder, name, description, request) are different
    param ($Local, $Online)

    foreach ($Name in 'folder', 'name', 'description', 'request') {
        if ((ConvertTo-CanonicalJson -Value $Local.$Name) -ne (ConvertTo-CanonicalJson -Value $Online.$Name)) { $Name }
    }
}

function Compare-Index {
    param ($Local, $Online)

    $Added   = @($Online.Keys | Where-Object { -not $Local.ContainsKey($_) } | Sort-Object)
    $Removed = @($Local.Keys | Where-Object { -not $Online.ContainsKey($_) } | Sort-Object)
    $Changed = @($Local.Keys | Where-Object { $Online.ContainsKey($_) -and $Online[$_].Hash -ne $Local[$_].Hash } | Sort-Object)

    return [PSCustomObject]@{ Added = $Added; Removed = $Removed; Changed = $Changed }
}

#EndRegion  [ Helper Functions ]

#Region     [ Get Collections ]

Write-Verbose " - (1/4) - $(Get-Date -Format MM-dd-HH:mm) - Reading the local collection [ $LocalPath ]"

$LocalBytes = [System.IO.File]::ReadAllBytes($LocalPath)

Write-Verbose " - (2/4) - $(Get-Date -Format MM-dd-HH:mm) - Reading the reference collection"

if ($PSCmdlet.ParameterSetName -eq 'File') {

    if (-not (Test-Path -Path $ReferencePath -PathType Leaf)) { throw "The reference collection was not found at [ $ReferencePath ]" }

    $Source      = $ReferencePath
    $OnlineBytes = [System.IO.File]::ReadAllBytes($ReferencePath)

}
else {

    $Source = $Uri

    # Windows PowerShell does not always negotiate TLS 1.2 by default
    if ($PSEdition -eq 'Desktop') {
        [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    }

    $Request = @{
        Uri             = $Uri
        Method          = 'GET'
        UseBasicParsing = $true
        UserAgent       = "Celerium.Chess-build (Compare-ChessSpec.ps1; PowerShell/$($PSVersionTable.PSVersion))"
        ErrorAction     = 'Stop'
    }

    try { $Response = Invoke-WebRequest @Request }
    catch { throw "Unable to download the online collection from [ $Uri ] - $($_.Exception.Message)" }

    $OnlineBytes = $Response.RawContentStream.ToArray()

}

# Both files are validated before anything is compared or replaced
$LocalCollection    = ConvertFrom-CollectionByte -Bytes $LocalBytes -Source $LocalPath
$OnlineCollection   = ConvertFrom-CollectionByte -Bytes $OnlineBytes -Source $Source

#EndRegion  [ Get Collections ]

#Region     [ Compare ]

$LocalHash  = Get-StringHash -Text ([System.Convert]::ToBase64String($LocalBytes))
$OnlineHash = Get-StringHash -Text ([System.Convert]::ToBase64String($OnlineBytes))

$Result = [PSCustomObject]@{
    Identical                   = ($LocalHash -eq $OnlineHash)
    LocalPath                   = $LocalPath
    Source                      = $Source
    LocalRequests               = 0
    OnlineRequests              = 0
    AddedEndpoints              = @()
    RemovedEndpoints            = @()
    ChangedEndpoints            = @()
    AlsoInAdditionalEndpoints   = @()
    Updated                     = $false
    ArchivePath                 = $null
}

Write-Verbose " - (3/4) - $(Get-Date -Format MM-dd-HH:mm) - Comparing the requests"

$LocalIndex     = Get-CollectionIndex -Items $LocalCollection.item
$OnlineIndex    = Get-CollectionIndex -Items $OnlineCollection.item

$Result.LocalRequests   = $LocalIndex.Count
$Result.OnlineRequests  = $OnlineIndex.Count

if (-not $Result.Identical) {

    $Endpoints = Compare-Index -Local $LocalIndex -Online $OnlineIndex

    $Result.AddedEndpoints      = $Endpoints.Added
    $Result.RemovedEndpoints    = $Endpoints.Removed
    $Result.ChangedEndpoints    = @(foreach ($Key in $Endpoints.Changed) {
        [PSCustomObject]@{
            Endpoint    = $Key
            Changes     = @(Get-ChangedProperty -Local $LocalIndex[$Key].Definition -Online $OnlineIndex[$Key].Definition)
        }
    })

    if ($Endpoints.Added.Count -and (Test-Path -Path $AdditionalJsonSpec -PathType Leaf)) {
        $AdditionalIndex = Get-CollectionIndex -Items ([System.IO.File]::ReadAllText($AdditionalJsonSpec) | ConvertFrom-Json).item
        $Result.AlsoInAdditionalEndpoints = @($Endpoints.Added | Where-Object { $AdditionalIndex.ContainsKey($_) })
    }

    # The bytes are different but every request is the same, such as a different order or formatting
    $Result.Identical = (-not $Endpoints.Added.Count) -and (-not $Endpoints.Removed.Count) -and (-not $Endpoints.Changed.Count)

}

#EndRegion  [ Compare ]

#Region     [ Update Local ]

Write-Verbose " - (4/4) - $(Get-Date -Format MM-dd-HH:mm) - Updating the local collection"

if ($UpdateLocal -and -not $Result.Identical) {

    $ArchiveFolder  = Join-Path -Path (Join-Path -Path (Join-Path -Path $RootPath -ChildPath 'build') -ChildPath 'Archive') -ChildPath (Get-Date -Format 'yyyyMMdd-HHmmss')
    $ArchiveFile    = Join-Path -Path $ArchiveFolder -ChildPath (Split-Path -Path $LocalPath -Leaf)

    if ($PSCmdlet.ShouldProcess($LocalPath, "Replace with the online collection (the old collection is copied to [ $ArchiveFile ])")) {

        New-Item -Path $ArchiveFolder -ItemType Directory -Force > $null
        Copy-Item -Path $LocalPath -Destination $ArchiveFile -Force
        [System.IO.File]::WriteAllBytes($LocalPath, $OnlineBytes)

        $Result.Updated     = $true
        $Result.ArchivePath = $ArchiveFile

        Write-Verbose 'The local collection was replaced. Run New-PublicFunctions.ps1 to regenerate the functions'

    }

}

#EndRegion  [ Update Local ]

Write-Verbose ''
Write-Verbose "END - $(Get-Date -Format yyyy-MM-dd-HH:mm)"
Write-Verbose ''

$TimeToComplete = New-TimeSpan -Start $StartDate -End (Get-Date)
Write-Verbose 'Time to complete'
Write-Verbose ($TimeToComplete | Select-Object * -ExcludeProperty Ticks,Total*,Milli* | Out-String)

$Result

if ($FailOnDifference -and -not $Result.Identical) {
    throw "The local collection [ $LocalPath ] is different from [ $Source ]: $($Result.AddedEndpoints.Count) endpoints added, $($Result.RemovedEndpoints.Count) removed, $($Result.ChangedEndpoints.Count) changed"
}
