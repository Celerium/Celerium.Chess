<#
.NOTES
    Copyright 1990-2027 Celerium

    NAME: Get-ChessSpec.ps1
    Type: PowerShell

        AUTHOR:  David Schulte
        DATE:    2026-11-22
        EMAIL:   celerium@Celerium.org

    TODO:

.SYNOPSIS
    Downloads the latest online Chess.com Postman collection to the docs folder

.DESCRIPTION
    The Get-ChessSpec.ps1 script downloads the Postman collection that Chess.com publishes for its
    published data API (https://www.chess.com/postman/collection-dev.json) and saves it to the docs folder as:

        Chess-Postman.json

    Chess.com does not publish an OpenAPI spec. The Postman collection (v2 format) is the spec that
    New-PublicFunctions.ps1 generates the public functions from. A Postman collection does not have a
    version, so the file name never changes

    The script never overwrites a different file without keeping it. When the file already exists & is
    different, the existing file is copied to build\Archive\<date> first. When the existing file is
    identical nothing is changed

    After a download that changed the file run New-PublicFunctions.ps1 to regenerate the functions

    The JSON text is saved exactly as it was downloaded (UTF-8 without BOM)

.PARAMETER Uri
    Url of the online Postman collection

    Default value: https://www.chess.com/postman/collection-dev.json

.PARAMETER ReferencePath
    Uses a local Postman collection file (JSON) instead of downloading one, helpful for testing or offline use

.PARAMETER FileName
    The name of the file that is saved in the output folder

    Default value: Chess-Postman.json

.PARAMETER OutputPath
    The folder to save the collection in

    Default value: the docs folder of the repository

.EXAMPLE
    .\Get-ChessSpec.ps1

    Downloads the online collection & saves it as docs\Chess-Postman.json

.EXAMPLE
    .\Get-ChessSpec.ps1 -ReferencePath .\collection-dev.json -Verbose

    Validates & saves a local copy of the collection & shows the progress

.EXAMPLE
    .\Get-ChessSpec.ps1 -WhatIf

    Shows what would be saved without writing any files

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
        [Parameter(Mandatory = $false, ParameterSetName = 'Online')]
        [ValidateNotNullOrEmpty()]
        [string]$Uri = 'https://www.chess.com/postman/collection-dev.json',

        [Parameter(Mandatory = $true, ParameterSetName = 'File')]
        [ValidateNotNullOrEmpty()]
        [string]$ReferencePath,

        [Parameter(Mandatory = $false)]
        [ValidatePattern('^[A-Za-z0-9._-]+\.json$')]
        [string]$FileName = 'Chess-Postman.json',

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string]$OutputPath
    )

#EndRegion  [ Parameters ]

Write-Verbose ''
Write-Verbose "START - $(Get-Date -Format yyyy-MM-dd-HH:mm)"
Write-Verbose ''

$StartDate = Get-Date

#Region     [ Prerequisites ]

$RootPath = Split-Path -Path $PSScriptRoot -Parent
if (-not $OutputPath) { $OutputPath = Join-Path -Path $RootPath -ChildPath 'docs' }

$Utf8NoBom = [System.Text.UTF8Encoding]::new($false)

#EndRegion  [ Prerequisites ]

#Region     [ Helper Functions ]

function Get-CollectionRequestCount {
    # Counts the requests of a Postman collection, folders can be nested
    param ($Items)

    $Count = 0
    foreach ($Item in @($Items)) {
        if ($Item.PSObject.Properties['item']) { $Count += Get-CollectionRequestCount -Items $Item.item }
        elseif ($Item.PSObject.Properties['request']) { $Count++ }
    }
    return $Count
}

#EndRegion  [ Helper Functions ]

#Region     [ Download ]

Write-Verbose " - (1/3) - $(Get-Date -Format MM-dd-HH:mm) - Getting the collection"

if ($PSCmdlet.ParameterSetName -eq 'File') {

    if (-not (Test-Path -Path $ReferencePath -PathType Leaf)) { throw "The reference collection was not found at [ $ReferencePath ]" }

    $Source = $ReferencePath
    $Text   = [System.IO.File]::ReadAllText($ReferencePath, [System.Text.Encoding]::UTF8)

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
        UserAgent       = "Celerium.Chess-build (Get-ChessSpec.ps1; PowerShell/$($PSVersionTable.PSVersion))"
        ErrorAction     = 'Stop'
    }

    try { $Response = Invoke-WebRequest @Request }
    catch { throw "Unable to download the collection from [ $Uri ] - $($_.Exception.Message)" }

    $Text = [System.Text.Encoding]::UTF8.GetString($Response.RawContentStream.ToArray())

}

$Text = $Text.TrimStart([char]0xFEFF)

#EndRegion  [ Download ]

#Region     [ Validate ]

Write-Verbose " - (2/3) - $(Get-Date -Format MM-dd-HH:mm) - Validating the collection"

try { $Collection = $Text | ConvertFrom-Json -ErrorAction Stop }
catch { throw "The collection from [ $Source ] is not valid JSON - $($_.Exception.Message)" }

if ("$($Collection.info.schema)" -notmatch 'getpostman\.com') { throw "The file from [ $Source ] is not a Postman collection, it does not have a Postman info.schema value" }

$RequestCount = Get-CollectionRequestCount -Items $Collection.item
if ($RequestCount -eq 0) { throw "The collection from [ $Source ] does not have any requests" }

$FilePath   = Join-Path -Path $OutputPath -ChildPath $FileName
$Bytes      = $Utf8NoBom.GetBytes($Text)

#EndRegion  [ Validate ]

#Region     [ Save ]

Write-Verbose " - (3/3) - $(Get-Date -Format MM-dd-HH:mm) - Saving [ $FilePath ]"

$Status      = 'Created'
$ArchiveFile = $null

if (Test-Path -Path $FilePath -PathType Leaf) {

    $Existing = [System.IO.File]::ReadAllBytes($FilePath)

    $Sha        = [System.Security.Cryptography.SHA256]::Create()
    $SameFile   = [System.BitConverter]::ToString($Sha.ComputeHash($Existing)) -eq [System.BitConverter]::ToString($Sha.ComputeHash($Bytes))
    $Sha.Dispose()

    $Status = if ($SameFile) { 'Unchanged' } else { 'Replaced' }

}

if ($Status -eq 'Replaced') {

    # The previous file is kept so that nothing is lost
    $ArchiveFolder  = Join-Path -Path (Join-Path -Path (Join-Path -Path $RootPath -ChildPath 'build') -ChildPath 'Archive') -ChildPath (Get-Date -Format 'yyyyMMdd-HHmmss')
    $ArchiveFile    = Join-Path -Path $ArchiveFolder -ChildPath $FileName

    if ($PSCmdlet.ShouldProcess($FilePath, "Replace with the new collection (the existing file is copied to [ $ArchiveFile ])")) {
        New-Item -Path $ArchiveFolder -ItemType Directory -Force > $null
        Copy-Item -Path $FilePath -Destination $ArchiveFile -Force
        [System.IO.File]::WriteAllBytes($FilePath, $Bytes)
    }
    else { $ArchiveFile = $null }

}
elseif ($Status -eq 'Created') {

    if ($PSCmdlet.ShouldProcess($FilePath, 'Save the collection')) {
        if (-not (Test-Path -Path $OutputPath -PathType Container)) { New-Item -Path $OutputPath -ItemType Directory -Force > $null }
        [System.IO.File]::WriteAllBytes($FilePath, $Bytes)
    }

}

#EndRegion  [ Save ]

Write-Verbose ''
Write-Verbose "END - $(Get-Date -Format yyyy-MM-dd-HH:mm)"
Write-Verbose ''

$TimeToComplete = New-TimeSpan -Start $StartDate -End (Get-Date)
Write-Verbose 'Time to complete'
Write-Verbose ($TimeToComplete | Select-Object * -ExcludeProperty Ticks,Total*,Milli* | Out-String)

[PSCustomObject]@{
    Status      = $Status
    Path        = $FilePath
    Title       = "$($Collection.info.name)"
    Requests    = $RequestCount
    Source      = $Source
    ArchivePath = $ArchiveFile
}
