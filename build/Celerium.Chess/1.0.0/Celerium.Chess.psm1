#Region '.\Private\ApiCalls\Invoke-ChessRequest.ps1' -1

function Invoke-ChessRequest {
<#
    .SYNOPSIS
        Makes an API request to Chess.com

    .DESCRIPTION
        The Invoke-ChessRequest cmdlet invokes an API request to the Chess.com published data API (PubAPI)

        This is an internal function that is used by all public functions

        The PubAPI is read-only and does not require authentication. A recognizable user agent
        should be used, see Add-ChessUserAgent

        GET requests are retried when Chess.com answers with a rate limit (429) or a temporary
        server error. Any other request is never retried

    .PARAMETER Method
        Defines the type of API method to use

        Allowed values:
        'GET', 'POST', 'PUT', 'PATCH', 'DELETE'

    .PARAMETER ResourceUri
        Defines the resource uri (url) path to use when creating the API call

        The path is appended to the base URI defined by Add-ChessBaseUri

    .PARAMETER Headers
        Hashtable of additional request headers

        The User-Agent header cannot be overwritten, use Add-ChessUserAgent instead

    .PARAMETER Data
        Optional object to send as the JSON request body

        A string is sent as is and must already be JSON, any other object is converted to JSON

    .EXAMPLE
        Invoke-ChessRequest -Method GET -ResourceUri '/pub/player/erik'

        Invoke a rest method against the defined resource

    .EXAMPLE
        Invoke-ChessRequest -ResourceUri '/pub/player/erik/games/2014/01/pgn'

        Returns the PGN text of the games because the response is not JSON

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.Chess/site/Internal/Invoke-ChessRequest.html
#>

    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $false)]
        [ValidateSet('GET', 'POST', 'PUT', 'PATCH', 'DELETE')]
        [string]$Method = 'GET',

        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [string]$ResourceUri,

        [Parameter(Mandatory = $false)]
        [hashtable]$Headers,

        [Parameter(Mandatory = $false)]
        $Data
    )

    begin {

        $FunctionName   = $MyInvocation.InvocationName
        $ParameterName  = $FunctionName + '_Parameters' -replace '-', '_'

        $BaseUri = Get-ChessBaseUri -WarningAction SilentlyContinue
        if (-not $BaseUri) {
            throw 'No base uri found, please run Add-ChessBaseUri to continue'
        }

        # Windows PowerShell does not always negotiate TLS 1.2 by default
        if ($PSEdition -eq 'Desktop') {
            [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
        }

        $UserAgent = if ($ChessModuleUserAgent) { $ChessModuleUserAgent } else { "Celerium.Chess - PowerShell/$($PSVersionTable.PSVersion)" }

        $RequestHeaders = @{}
        foreach ($Key in $Headers.Keys) { $RequestHeaders[$Key] = $Headers[$Key] }
        $RequestHeaders['Accept'] = 'application/json, application/vnd.chess-pgn;q=0.9, text/plain;q=0.8, */*;q=0.1'

        $ResourceUri = '/' + $ResourceUri.TrimStart('/')

        # Windows PowerShell can not convert large JSON responses with ConvertFrom-Json
        function ConvertFrom-LargeJson {
            param ([string]$Json)

            Add-Type -AssemblyName System.Web.Extensions
            $Serializer = [System.Web.Script.Serialization.JavaScriptSerializer]::new()
            $Serializer.MaxJsonLength   = [int]::MaxValue
            $Serializer.RecursionLimit  = 1000

            function ConvertTo-PSObject {
                param ($InputObject)

                if ($InputObject -is [System.Collections.IDictionary]) {
                    $Result = [ordered]@{}
                    foreach ($Key in $InputObject.Keys) { $Result[$Key] = ConvertTo-PSObject -InputObject $InputObject[$Key] }
                    return [PSCustomObject]$Result
                }

                if ($InputObject -is [System.Collections.IEnumerable] -and $InputObject -isnot [string]) {
                    return , @( foreach ($Item in $InputObject) { ConvertTo-PSObject -InputObject $Item } )
                }

                return $InputObject
            }

            return ConvertTo-PSObject -InputObject $Serializer.DeserializeObject($Json)
        }

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        $IsWrite = $Method -ne 'GET'

        $InvokeParams = @{
            Method          = $Method
            Uri             = $BaseUri + $ResourceUri
            Headers         = $RequestHeaders
            UserAgent       = $UserAgent
            UseBasicParsing = $true
            ErrorAction     = 'Stop'
        }

        if ($PSBoundParameters.ContainsKey('Data')) {
            $InvokeParams.Body          = if ($Data -is [string]) { $Data } else { ConvertTo-Json -InputObject $Data -Depth 100 -Compress }
            $InvokeParams.ContentType   = 'application/json; charset=utf-8'
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        $RetryCount = 0
        $RetryMax   = 3

        while ($true) {

            try {

                $WebResponse = Invoke-WebRequest @InvokeParams
                break

            }
            catch {

                $ErrorRecord    = $_
                $StatusCode     = $null
                $RetryAfter     = $null
                $Detail         = $ErrorRecord.Exception.Message

                if ($ErrorRecord.Exception.Response) {

                    $StatusCode = [int]$ErrorRecord.Exception.Response.StatusCode

                    try {
                        $ResponseHeaders = $ErrorRecord.Exception.Response.Headers
                        if ($ResponseHeaders.GetType().Name -eq 'HttpResponseHeaders') {
                            if ($ResponseHeaders.RetryAfter.Delta) { $RetryAfter = [int]$ResponseHeaders.RetryAfter.Delta.TotalSeconds }
                        }
                        elseif ($ResponseHeaders['Retry-After']) { $RetryAfter = [int]$ResponseHeaders['Retry-After'] }
                    }
                    catch { Write-Verbose "[ $FunctionName ] - Unable to read the Retry-After header" }

                    # Windows PowerShell does not add the response body to the error details
                    $Body = $ErrorRecord.ErrorDetails.Message
                    if (-not $Body -and $PSEdition -eq 'Desktop') {
                        try { $Body = [System.IO.StreamReader]::new($ErrorRecord.Exception.Response.GetResponseStream()).ReadToEnd() }
                        catch { Write-Verbose "[ $FunctionName ] - Unable to read the response body" }
                    }

                    # Chess.com answers with {"code":0,"message":"..."}
                    if ($Body) {
                        try { $ApiError = $Body | ConvertFrom-Json -ErrorAction Stop; if ($ApiError.message) { $Detail = $ApiError.message } }
                        catch { $Detail = $Body }
                    }

                }

                # A write request is never sent again because it could be applied twice
                $Retryable = (-not $IsWrite) -and ( ($null -eq $StatusCode) -or ($StatusCode -in 429, 502, 503, 504) )

                if (-not $Retryable) {

                    Write-Verbose "[ $FunctionName ] - The [ Invoke_ChessRequest_Parameters ] variable and the _Parameters variable of the calling function can provide extra details"

                    switch ($StatusCode) {
                        404     { throw "Invoke-ChessRequest : [ 404 ] Not found, $Detail - [ $ResourceUri ]" }
                        410     { throw "Invoke-ChessRequest : [ 410 ] Gone, this data is no longer available - [ $ResourceUri ]" }
                        default { throw "Invoke-ChessRequest : [ $StatusCode ] $Detail - [ $ResourceUri ]" }
                    }

                }

                $RetryCount++
                if ($RetryCount -ge $RetryMax) {
                    throw "Invoke-ChessRequest : Maximum retry attempts reached [ $RetryCount/$RetryMax ] - [ $StatusCode ] $Detail - [ $ResourceUri ]"
                }

                $WaitTime = [Math]::Min([Math]::Pow(2, $RetryCount) + (Get-Random -Minimum 0 -Maximum 5), 60)
                if ($RetryAfter) { $WaitTime = [Math]::Min($RetryAfter, 120) }

                Write-Warning "Invoke-ChessRequest : [ $StatusCode ] Retrying request [ $ResourceUri ] in [ $WaitTime ] seconds - Attempt [ $RetryCount/$RetryMax ]"
                Start-Sleep -Seconds $WaitTime

            }

        }

        # Windows PowerShell decodes responses without a charset as ISO-8859-1
        $Content        = [System.Text.Encoding]::UTF8.GetString($WebResponse.RawContentStream.ToArray())
        $ContentType    = "$($WebResponse.Headers['Content-Type'])"

        # The PGN endpoints return text that also starts with a [ character
        $IsJson = if ($ContentType) { $ContentType -match 'json' } else { $Content.TrimStart() -match '^[\{\[]' }

        if (-not $IsJson) { return $Content }

        if (-not $Content.Trim()) { return [PSCustomObject]@{} }

        if ($PSEdition -eq 'Desktop' -and $Content.Length -gt 1MB) { return ConvertFrom-LargeJson -Json $Content }

        return ($Content | ConvertFrom-Json)

    }

    end {}

}
#EndRegion '.\Private\ApiCalls\Invoke-ChessRequest.ps1' 243
#Region '.\Private\Connection\Add-ChessBaseUri.ps1' -1

function Add-ChessBaseUri {
<#
    .SYNOPSIS
        Sets the base URI for the Chess.com API connection

    .DESCRIPTION
        The Add-ChessBaseUri cmdlet sets the base URI which is used
        to construct the full URI for all API calls

        Only the scheme and host are kept, the API paths such as /pub/player
        are added by each function

        The default base URI (https://api.chess.com) is set when the module is imported

    .PARAMETER BaseUri
        Sets the base URI for the Chess.com API connection

        The base URI must be an absolute https url

        Example: https://api.chess.com

    .EXAMPLE
        Add-ChessBaseUri -BaseUri 'https://api.chess.com'

        The base URI will use https://api.chess.com

    .EXAMPLE
        'https://api.chess.com/pub/player/erik' | Add-ChessBaseUri

        The base URI is passed in from the pipeline and only the scheme & host are kept
        https://api.chess.com

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.Chess/site/Internal/Add-ChessBaseUri.html
#>

    [CmdletBinding()]
    [Alias('Set-ChessBaseUri')]
    param (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true, Position = 0)]
        [ValidateNotNullOrEmpty()]
        [string]$BaseUri
    )

    begin {}

    process {

        $ParsedUri = $null
        if (-not [System.Uri]::TryCreate($BaseUri.Trim(), [System.UriKind]::Absolute, [ref]$ParsedUri) -or $ParsedUri.Scheme -ne 'https') {
            throw "The base URI [ $BaseUri ] is not valid, it must be an absolute https url such as https://api.chess.com"
        }

        $NormalizedUri = $ParsedUri.GetLeftPart([System.UriPartial]::Authority)

        Write-Verbose "Using URI: [ $NormalizedUri ]"
        Set-Variable -Name 'ChessModuleBaseUri' -Value $NormalizedUri -Scope Global -Force -Confirm:$false -WhatIf:$false

    }

    end {}

}
#EndRegion '.\Private\Connection\Add-ChessBaseUri.ps1' 67
#Region '.\Private\Connection\Add-ChessUserAgent.ps1' -1

function Add-ChessUserAgent {
<#
    .SYNOPSIS
        Sets the user agent used for the Chess.com API connection

    .DESCRIPTION
        The Add-ChessUserAgent cmdlet builds the user agent that is sent with every API call

        Chess.com recommends that every application sends a recognizable user agent that
        contains contact information. If abnormal or suspicious activity is detected Chess.com
        will try to contact the owner of the application before blocking it

        The default user agent is set when the module is imported and does not contain contact information

    .PARAMETER Contact
        Contact information that is added to the user agent such as an email address or a username

        Example: me@example.com

    .EXAMPLE
        Add-ChessUserAgent -Contact 'me@example.com'

        The user agent will be similar to:
            Celerium.Chess/1.1.0 (PowerShell/7.5.0; Windows; contact: me@example.com)

    .EXAMPLE
        Add-ChessUserAgent

        Resets the user agent to the default without any contact information

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.Chess/site/Internal/Add-ChessUserAgent.html
#>

    [CmdletBinding()]
    [Alias('Set-ChessUserAgent')]
    param (
        [Parameter(Mandatory = $false, ValueFromPipeline = $true, Position = 0)]
        [ValidatePattern('^[^\r\n]*$')]
        [string]$Contact
    )

    begin {

        # The module version is not set yet while the module is being imported, so it is read from the manifest
        $Module         = $MyInvocation.MyCommand.Module
        $ModuleVersion  = if ($Module.Version -and $Module.Version -gt [version]'0.0') { $Module.Version.ToString() } else { $null }

        if (-not $ModuleVersion -and $Module.ModuleBase) {
            $ManifestPath = Join-Path -Path $Module.ModuleBase -ChildPath 'Celerium.Chess.psd1'
            if (Test-Path -Path $ManifestPath -PathType Leaf) { $ModuleVersion = (Import-PowerShellDataFile -Path $ManifestPath).ModuleVersion }
        }

        if (-not $ModuleVersion) { $ModuleVersion = '0.0.0' }

        $Platform = if ($PSEdition -eq 'Desktop') { 'Windows' }
                    elseif ($IsWindows) { 'Windows' }
                    elseif ($IsMacOS)   { 'macOS' }
                    elseif ($IsLinux)   { 'Linux' }
                    else                { 'Unknown' }

    }

    process {

        $Details = @("PowerShell/$($PSVersionTable.PSVersion)", $Platform)
        if ($Contact -and $Contact.Trim()) { $Details += "contact: $($Contact.Trim())" }

        $UserAgent = "Celerium.Chess/$ModuleVersion ($($Details -join '; '))"

        Write-Verbose "Using user agent: [ $UserAgent ]"
        Set-Variable -Name 'ChessModuleContact'     -Value $(if ($Contact) { $Contact.Trim() } else { $null }) -Scope Global -Force -Confirm:$false -WhatIf:$false
        Set-Variable -Name 'ChessModuleUserAgent'   -Value $UserAgent -Scope Global -Force -Confirm:$false -WhatIf:$false

    }

    end {}

}
#EndRegion '.\Private\Connection\Add-ChessUserAgent.ps1' 83
#Region '.\Private\Connection\Get-ChessBaseUri.ps1' -1

function Get-ChessBaseUri {
<#
    .SYNOPSIS
        Shows the Chess.com base URI

    .DESCRIPTION
        The Get-ChessBaseUri cmdlet shows the Chess.com base URI from
        the global variable

    .EXAMPLE
        Get-ChessBaseUri

        Shows the Chess.com base URI value defined in the global variable

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.Chess/site/Internal/Get-ChessBaseUri.html
#>

    [CmdletBinding()]
    param ()

    begin {}

    process {

        if ($ChessModuleBaseUri) { $ChessModuleBaseUri }
        else { Write-Warning 'The Chess.com base URI is not set. Run Add-ChessBaseUri to set the base URI.' }

    }

    end {}

}
#EndRegion '.\Private\Connection\Get-ChessBaseUri.ps1' 37
#Region '.\Private\Connection\Get-ChessUserAgent.ps1' -1

function Get-ChessUserAgent {
<#
    .SYNOPSIS
        Shows the Chess.com user agent

    .DESCRIPTION
        The Get-ChessUserAgent cmdlet shows the user agent that is sent with every
        API call from the global variable

    .EXAMPLE
        Get-ChessUserAgent

        Shows the user agent value defined in the global variable

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.Chess/site/Internal/Get-ChessUserAgent.html
#>

    [CmdletBinding()]
    param ()

    begin {}

    process {

        if ($ChessModuleUserAgent) { $ChessModuleUserAgent }
        else { Write-Warning 'The Chess.com user agent is not set. Run Add-ChessUserAgent to set the user agent.' }

    }

    end {}

}
#EndRegion '.\Private\Connection\Get-ChessUserAgent.ps1' 37
#Region '.\Private\Connection\Remove-ChessBaseUri.ps1' -1

function Remove-ChessBaseUri {
<#
    .SYNOPSIS
        Removes the Chess.com base URI global variable

    .DESCRIPTION
        The Remove-ChessBaseUri cmdlet removes the Chess.com base URI from
        the global variable

        Requests cannot be sent until a base URI is set again with Add-ChessBaseUri

    .EXAMPLE
        Remove-ChessBaseUri

        Removes the Chess.com base URI value from the global variable

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.Chess/site/Internal/Remove-ChessBaseUri.html
#>

    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'None')]
    param ()

    begin {}

    process {

        if ($ChessModuleBaseUri) {
            if ($PSCmdlet.ShouldProcess('ChessModuleBaseUri')) {
                Remove-Variable -Name 'ChessModuleBaseUri' -Scope Global -Force
            }
        }
        else { Write-Warning 'The Chess.com base URI variable is not set. Nothing to remove' }

    }

    end {}

}
#EndRegion '.\Private\Connection\Remove-ChessBaseUri.ps1' 43
#Region '.\Private\Connection\Remove-ChessUserAgent.ps1' -1

function Remove-ChessUserAgent {
<#
    .SYNOPSIS
        Removes the Chess.com user agent global variables

    .DESCRIPTION
        The Remove-ChessUserAgent cmdlet removes the Chess.com user agent & contact
        information from the global variables

        Requests are sent with the default PowerShell user agent until Add-ChessUserAgent is run again

    .EXAMPLE
        Remove-ChessUserAgent

        Removes the Chess.com user agent & contact information from the global variables

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.Chess/site/Internal/Remove-ChessUserAgent.html
#>

    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'None')]
    param ()

    begin {}

    process {

        if ($ChessModuleUserAgent) {
            if ($PSCmdlet.ShouldProcess('ChessModuleUserAgent')) {
                Remove-Variable -Name 'ChessModuleUserAgent' -Scope Global -Force
                Remove-Variable -Name 'ChessModuleContact' -Scope Global -Force -ErrorAction SilentlyContinue
            }
        }
        else { Write-Warning 'The Chess.com user agent variable is not set. Nothing to remove' }

    }

    end {}

}
#EndRegion '.\Private\Connection\Remove-ChessUserAgent.ps1' 44
#Region '.\Private\ModuleSettings\Export-ChessModuleSettings.ps1' -1

function Export-ChessModuleSettings {
<#
    .SYNOPSIS
        Exports the Chess.com base URI & contact configuration information to file

    .DESCRIPTION
        The Export-ChessModuleSettings cmdlet exports the Chess.com base URI & the
        user agent contact information to a configuration file

        The Chess.com published data API does not require authentication so the
        configuration file does not contain any secrets

    .PARAMETER ChessConfigPath
        Define the location to store the Chess.com configuration file

        By default the configuration file is stored in the following location:
            Windows         : $HOME\Celerium.Chess
            Linux & macOS   : $HOME/.Celerium.Chess

    .PARAMETER ChessConfigFile
        Define the name of the Chess.com configuration file

        By default the configuration file is named:
            config.psd1

    .EXAMPLE
        Export-ChessModuleSettings

        Validates that the base URI is set then exports the values to the
        current user's Chess.com configuration file located at:
            $HOME\Celerium.Chess\config.psd1

    .EXAMPLE
        Export-ChessModuleSettings -ChessConfigPath C:\Celerium.Chess -ChessConfigFile MyConfig.psd1

        Validates that the base URI is set then exports the values to the
        Chess.com configuration file located at:
            C:\Celerium.Chess\MyConfig.psd1

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.Chess/site/Internal/Export-ChessModuleSettings.html
#>

    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'None')]
    param (
        [Parameter(Mandatory = $false)]
        [string]$ChessConfigPath = $(Join-Path -Path $HOME -ChildPath $(if ($IsWindows -or $PSEdition -eq 'Desktop') { 'Celerium.Chess' } else { '.Celerium.Chess' })),

        [Parameter(Mandatory = $false)]
        [string]$ChessConfigFile = 'config.psd1'
    )

    begin {}

    process {

        $ChessConfig = Join-Path -Path $ChessConfigPath -ChildPath $ChessConfigFile

        if (-not $ChessModuleBaseUri) {
            throw 'Failed to export Chess module settings, the required module variable [ ChessModuleBaseUri ] is not set'
        }

        $Contact = if ($ChessModuleContact) { $ChessModuleContact } else { '' }

        $Content = @"
@{
    ChessModuleBaseUri = '$($ChessModuleBaseUri -replace "'", "''")'
    ChessModuleContact = '$($Contact -replace "'", "''")'
}

"@

        if ($PSCmdlet.ShouldProcess($ChessConfig, 'Export the Chess module settings')) {

            $Directory = New-Item -Path $ChessConfigPath -ItemType Directory -Force

            if ($IsWindows -or $PSEdition -eq 'Desktop') { $Directory.Attributes = $Directory.Attributes -bor [System.IO.FileAttributes]::Hidden }

            [System.IO.File]::WriteAllText($ChessConfig, $Content, [System.Text.UTF8Encoding]::new($false))

        }

    }

    end {}

}
#EndRegion '.\Private\ModuleSettings\Export-ChessModuleSettings.ps1' 91
#Region '.\Private\ModuleSettings\Get-ChessModuleSettings.ps1' -1

function Get-ChessModuleSettings {
<#
    .SYNOPSIS
        Gets the saved Chess.com configuration information

    .DESCRIPTION
        The Get-ChessModuleSettings cmdlet gets the Chess.com base URI & contact information
        stored in the Chess.com configuration file

    .PARAMETER ChessConfigPath
        Define the location of the Chess.com configuration file

        By default the configuration file is stored in the following location:
            Windows         : $HOME\Celerium.Chess
            Linux & macOS   : $HOME/.Celerium.Chess

    .PARAMETER ChessConfigFile
        Define the name of the Chess.com configuration file

        By default the configuration file is named:
            config.psd1

    .PARAMETER OpenConfigFile
        Opens the configuration file instead of returning its values

    .EXAMPLE
        Get-ChessModuleSettings

        Gets the saved configuration from the default location

    .EXAMPLE
        Get-ChessModuleSettings -ChessConfigPath C:\Celerium.Chess -ChessConfigFile MyConfig.psd1

        Gets the saved configuration located at:
            C:\Celerium.Chess\MyConfig.psd1

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.Chess/site/Internal/Get-ChessModuleSettings.html
#>

    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $false)]
        [string]$ChessConfigPath = $(Join-Path -Path $HOME -ChildPath $(if ($IsWindows -or $PSEdition -eq 'Desktop') { 'Celerium.Chess' } else { '.Celerium.Chess' })),

        [Parameter(Mandatory = $false)]
        [string]$ChessConfigFile = 'config.psd1',

        [Parameter(Mandatory = $false)]
        [switch]$OpenConfigFile
    )

    begin {

        $ChessConfig = Join-Path -Path $ChessConfigPath -ChildPath $ChessConfigFile

    }

    process {

        if (Test-Path -Path $ChessConfig -PathType Leaf) {

            if ($OpenConfigFile) { Invoke-Item -Path $ChessConfig }
            else { Import-PowerShellDataFile -Path $ChessConfig }

        }
        else { Write-Verbose "No configuration file found at [ $ChessConfig ]" }

    }

    end {}

}
#EndRegion '.\Private\ModuleSettings\Get-ChessModuleSettings.ps1' 77
#Region '.\Private\ModuleSettings\Import-ChessModuleSettings.ps1' -1

function Import-ChessModuleSettings {
<#
    .SYNOPSIS
        Imports the Chess.com base URI & contact configuration information to the current session

    .DESCRIPTION
        The Import-ChessModuleSettings cmdlet sets the default Chess.com base URI (https://api.chess.com)
        and user agent, then imports the values stored in the Chess.com configuration file
        to the current session

        The CHESS_BASE_URI & CHESS_CONTACT environment variables are also supported and
        take precedence over the values stored in the configuration file

        This cmdlet runs automatically when the module is imported

    .PARAMETER ChessConfigPath
        Define the location of the Chess.com configuration file

        By default the configuration file is stored in the following location:
            Windows         : $HOME\Celerium.Chess
            Linux & macOS   : $HOME/.Celerium.Chess

    .PARAMETER ChessConfigFile
        Define the name of the Chess.com configuration file

        By default the configuration file is named:
            config.psd1

    .EXAMPLE
        Import-ChessModuleSettings

        Sets the defaults and imports the configuration file created with Export-ChessModuleSettings
        if it exists

    .EXAMPLE
        Import-ChessModuleSettings -ChessConfigPath C:\Celerium.Chess -ChessConfigFile MyConfig.psd1

        Sets the defaults and imports the configuration file located at:
            C:\Celerium.Chess\MyConfig.psd1

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.Chess/site/Internal/Import-ChessModuleSettings.html
#>

    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $false)]
        [string]$ChessConfigPath = $(Join-Path -Path $HOME -ChildPath $(if ($IsWindows -or $PSEdition -eq 'Desktop') { 'Celerium.Chess' } else { '.Celerium.Chess' })),

        [Parameter(Mandatory = $false)]
        [string]$ChessConfigFile = 'config.psd1'
    )

    begin {

        $ChessConfig = Join-Path -Path $ChessConfigPath -ChildPath $ChessConfigFile

    }

    process {

        $BaseUri = 'https://api.chess.com'
        $Contact = $null

        if (Test-Path -Path $ChessConfig -PathType Leaf) {

            try {

                $TempConfig = Import-PowerShellDataFile -Path $ChessConfig -ErrorAction Stop

                if ($TempConfig.ChessModuleBaseUri) { $BaseUri = $TempConfig.ChessModuleBaseUri }
                if ($TempConfig.ChessModuleContact) { $Contact = $TempConfig.ChessModuleContact }

                Write-Verbose "Celerium.Chess module configuration loaded successfully from [ $ChessConfig ]"

            }
            catch { Write-Warning "The Celerium.Chess module configuration at [ $ChessConfig ] could not be loaded - $($_.Exception.Message)" }

        }
        else { Write-Verbose "No configuration file found at [ $ChessConfig ], the defaults are used" }

        # Environment variables take precedence & are the recommended method for CI\CD
        if ($env:CHESS_BASE_URI) { $BaseUri = $env:CHESS_BASE_URI }
        if ($env:CHESS_CONTACT)  { $Contact = $env:CHESS_CONTACT }

        try { Add-ChessBaseUri -BaseUri $BaseUri }
        catch {
            Write-Warning "The base URI [ $BaseUri ] is not valid, the default is used - $($_.Exception.Message)"
            Add-ChessBaseUri -BaseUri 'https://api.chess.com'
        }

        try { Add-ChessUserAgent -Contact $Contact }
        catch {
            Write-Warning "The contact information is not valid, the default user agent is used - $($_.Exception.Message)"
            Add-ChessUserAgent
        }

    }

    end {}

}
#EndRegion '.\Private\ModuleSettings\Import-ChessModuleSettings.ps1' 106
#Region '.\Private\ModuleSettings\Initialize-ChessModuleSettings.ps1' -1

#Used to auto load either the default settings or saved configurations when the module is imported
Import-ChessModuleSettings -Verbose:$false
#EndRegion '.\Private\ModuleSettings\Initialize-ChessModuleSettings.ps1' 3
#Region '.\Private\ModuleSettings\Remove-ChessModuleSettings.ps1' -1

function Remove-ChessModuleSettings {
<#
    .SYNOPSIS
        Removes the stored Chess.com configuration folder & optionally the module variables

    .DESCRIPTION
        The Remove-ChessModuleSettings cmdlet removes the Chess.com configuration folder
        and all of its files from the local system

        Optionally the base URI & user agent variables of the current session
        can be removed as well

    .PARAMETER ChessConfigPath
        Define the location of the Chess.com configuration folder

        By default the configuration folder is located at:
            Windows         : $HOME\Celerium.Chess
            Linux & macOS   : $HOME/.Celerium.Chess

    .PARAMETER AndVariables
        Also removes the base URI & user agent variables of the current session

    .EXAMPLE
        Remove-ChessModuleSettings

        Removes the Chess.com configuration folder from the default location

    .EXAMPLE
        Remove-ChessModuleSettings -AndVariables

        Removes the Chess.com configuration folder from the default location and
        the module variables from the current session

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.Chess/site/Internal/Remove-ChessModuleSettings.html
#>

    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'None')]
    param (
        [Parameter(Mandatory = $false)]
        [string]$ChessConfigPath = $(Join-Path -Path $HOME -ChildPath $(if ($IsWindows -or $PSEdition -eq 'Desktop') { 'Celerium.Chess' } else { '.Celerium.Chess' })),

        [Parameter(Mandatory = $false)]
        [switch]$AndVariables
    )

    begin {}

    process {

        if (Test-Path -Path $ChessConfigPath) {

            if ($PSCmdlet.ShouldProcess($ChessConfigPath, 'Remove the Chess module configuration folder')) {

                Remove-Item -Path $ChessConfigPath -Recurse -Force

                if (Test-Path -Path $ChessConfigPath) { Write-Error "The Celerium.Chess configuration folder could not be removed from [ $ChessConfigPath ]" }
                else { Write-Verbose "The Celerium.Chess configuration folder has been removed from [ $ChessConfigPath ]" }

            }

        }
        else { Write-Warning "No configuration folder found at [ $ChessConfigPath ]" }

        if ($AndVariables) {
            Remove-ChessUserAgent -WhatIf:$WhatIfPreference -WarningAction SilentlyContinue
            Remove-ChessBaseUri -WhatIf:$WhatIfPreference -WarningAction SilentlyContinue
        }

    }

    end {}

}
#EndRegion '.\Private\ModuleSettings\Remove-ChessModuleSettings.ps1' 78
#Region '.\Public\Club\Get-ChessClubMembers.ps1' -1

function Get-ChessClubMembers {
<#
    .SYNOPSIS
        Club Members

    .DESCRIPTION
        The Get-ChessClubMembers cmdlet invokes the GET method of the /pub/club/{ClubId}/members endpoint (Club Members)

        Get the members of a club grouped by their activity level (weekly, monthly, all time).

    .PARAMETER ClubId
        The url ID of the club
        This is the last part of the club url, such as pro-chess-league-late-qualifier

    .EXAMPLE
        Get-ChessClubMembers -ClubId 'pro-chess-league-late-qualifier'

        Returns the result of the /pub/club/{ClubId}/members endpoint

    .EXAMPLE
        'pro-chess-league-late-qualifier' | Get-ChessClubMembers

        Sends each value from the pipeline to the /pub/club/{ClubId}/members endpoint

    .NOTES
        Endpoint : GET /pub/club/{ClubId}/members

    .LINK
        https://celerium.github.io/Celerium.Chess/site/Club/Get-ChessClubMembers.html

    .LINK
        https://www.chess.com/news/view/published-data-api#pubapi-endpoint-club-members
#>

    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true)]
        [ValidatePattern('^[A-Za-z0-9_-]+$')]
        [string]$ClubId
    )

    begin {

        $FunctionName   = $MyInvocation.InvocationName
        $ParameterName  = $FunctionName + '_Parameters' -replace '-', '_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        $ResourceUri = "/pub/club/$([System.Uri]::EscapeDataString($ClubId))/members"

        $InvokeParams = @{
            Method      = 'GET'
            ResourceUri = $ResourceUri
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-ChessRequest @InvokeParams

    }

    end {}

}
#EndRegion '.\Public\Club\Get-ChessClubMembers.ps1' 69
#Region '.\Public\Club\Get-ChessClubProfile.ps1' -1

function Get-ChessClubProfile {
<#
    .SYNOPSIS
        Club Profile

    .DESCRIPTION
        The Get-ChessClubProfile cmdlet invokes the GET method of the /pub/club/{ClubId} endpoint (Club Profile)

        Get additional details about a club.

    .PARAMETER ClubId
        The url ID of the club
        This is the last part of the club url, such as pro-chess-league-late-qualifier

    .EXAMPLE
        Get-ChessClubProfile -ClubId 'pro-chess-league-late-qualifier'

        Returns the result of the /pub/club/{ClubId} endpoint

    .EXAMPLE
        'pro-chess-league-late-qualifier' | Get-ChessClubProfile

        Sends each value from the pipeline to the /pub/club/{ClubId} endpoint

    .NOTES
        Endpoint : GET /pub/club/{ClubId}

    .LINK
        https://celerium.github.io/Celerium.Chess/site/Club/Get-ChessClubProfile.html

    .LINK
        https://www.chess.com/news/view/published-data-api#pubapi-endpoint-club-profile
#>

    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true)]
        [ValidatePattern('^[A-Za-z0-9_-]+$')]
        [string]$ClubId
    )

    begin {

        $FunctionName   = $MyInvocation.InvocationName
        $ParameterName  = $FunctionName + '_Parameters' -replace '-', '_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        $ResourceUri = "/pub/club/$([System.Uri]::EscapeDataString($ClubId))"

        $InvokeParams = @{
            Method      = 'GET'
            ResourceUri = $ResourceUri
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-ChessRequest @InvokeParams

    }

    end {}

}
#EndRegion '.\Public\Club\Get-ChessClubProfile.ps1' 69
#Region '.\Public\Club\Get-ChessClubTeamMatches.ps1' -1

function Get-ChessClubTeamMatches {
<#
    .SYNOPSIS
        Club Team Matches

    .DESCRIPTION
        The Get-ChessClubTeamMatches cmdlet invokes the GET method of the /pub/club/{ClubId}/matches endpoint (Club Team Matches)

        Get the daily and club matches of a club grouped by status (registered, in progress, finished).

    .PARAMETER ClubId
        The url ID of the club
        This is the last part of the club url, such as pro-chess-league-late-qualifier

    .EXAMPLE
        Get-ChessClubTeamMatches -ClubId 'pro-chess-league-late-qualifier'

        Returns the result of the /pub/club/{ClubId}/matches endpoint

    .EXAMPLE
        'pro-chess-league-late-qualifier' | Get-ChessClubTeamMatches

        Sends each value from the pipeline to the /pub/club/{ClubId}/matches endpoint

    .NOTES
        Endpoint : GET /pub/club/{ClubId}/matches

    .LINK
        https://celerium.github.io/Celerium.Chess/site/Club/Get-ChessClubTeamMatches.html

    .LINK
        https://www.chess.com/news/view/published-data-api#pubapi-endpoint-club-matches
#>

    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true)]
        [ValidatePattern('^[A-Za-z0-9_-]+$')]
        [string]$ClubId
    )

    begin {

        $FunctionName   = $MyInvocation.InvocationName
        $ParameterName  = $FunctionName + '_Parameters' -replace '-', '_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        $ResourceUri = "/pub/club/$([System.Uri]::EscapeDataString($ClubId))/matches"

        $InvokeParams = @{
            Method      = 'GET'
            ResourceUri = $ResourceUri
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-ChessRequest @InvokeParams

    }

    end {}

}
#EndRegion '.\Public\Club\Get-ChessClubTeamMatches.ps1' 69
#Region '.\Public\Country\Get-ChessCountry.ps1' -1

function Get-ChessCountry {
<#
    .SYNOPSIS
        Country

    .DESCRIPTION
        The Get-ChessCountry cmdlet invokes the GET method of the /pub/country/{CountryCode} endpoint (Country)

        Get additional details about a country.

    .PARAMETER CountryCode
        The 2 letter ISO 3166 country code
        The country code is sent to Chess.com in upper case

    .EXAMPLE
        Get-ChessCountry -CountryCode 'DE'

        Returns the result of the /pub/country/{CountryCode} endpoint

    .EXAMPLE
        'DE' | Get-ChessCountry

        Sends each value from the pipeline to the /pub/country/{CountryCode} endpoint

    .NOTES
        Endpoint : GET /pub/country/{CountryCode}

    .LINK
        https://celerium.github.io/Celerium.Chess/site/Country/Get-ChessCountry.html

    .LINK
        https://www.chess.com/news/view/published-data-api#pubapi-endpoint-country-profile
#>

    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true)]
        [ValidatePattern('^[A-Za-z]{2}$')]
        [string]$CountryCode
    )

    begin {

        $FunctionName   = $MyInvocation.InvocationName
        $ParameterName  = $FunctionName + '_Parameters' -replace '-', '_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        $ResourceUri = "/pub/country/$([System.Uri]::EscapeDataString($CountryCode.ToUpperInvariant()))"

        $InvokeParams = @{
            Method      = 'GET'
            ResourceUri = $ResourceUri
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-ChessRequest @InvokeParams

    }

    end {}

}
#EndRegion '.\Public\Country\Get-ChessCountry.ps1' 69
#Region '.\Public\Country\Get-ChessCountryClubs.ps1' -1

function Get-ChessCountryClubs {
<#
    .SYNOPSIS
        Country Clubs

    .DESCRIPTION
        The Get-ChessCountryClubs cmdlet invokes the GET method of the /pub/country/{CountryCode}/clubs endpoint (Country Clubs)

        Get the urls of the clubs that are in or associated with a country.

    .PARAMETER CountryCode
        The 2 letter ISO 3166 country code
        The country code is sent to Chess.com in upper case

    .EXAMPLE
        Get-ChessCountryClubs -CountryCode 'DE'

        Returns the result of the /pub/country/{CountryCode}/clubs endpoint

    .EXAMPLE
        'DE' | Get-ChessCountryClubs

        Sends each value from the pipeline to the /pub/country/{CountryCode}/clubs endpoint

    .NOTES
        Endpoint : GET /pub/country/{CountryCode}/clubs

    .LINK
        https://celerium.github.io/Celerium.Chess/site/Country/Get-ChessCountryClubs.html

    .LINK
        https://www.chess.com/news/view/published-data-api#pubapi-endpoint-country-clubs
#>

    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true)]
        [ValidatePattern('^[A-Za-z]{2}$')]
        [string]$CountryCode
    )

    begin {

        $FunctionName   = $MyInvocation.InvocationName
        $ParameterName  = $FunctionName + '_Parameters' -replace '-', '_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        $ResourceUri = "/pub/country/$([System.Uri]::EscapeDataString($CountryCode.ToUpperInvariant()))/clubs"

        $InvokeParams = @{
            Method      = 'GET'
            ResourceUri = $ResourceUri
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-ChessRequest @InvokeParams

    }

    end {}

}
#EndRegion '.\Public\Country\Get-ChessCountryClubs.ps1' 69
#Region '.\Public\Country\Get-ChessCountryPlayers.ps1' -1

function Get-ChessCountryPlayers {
<#
    .SYNOPSIS
        Country Players

    .DESCRIPTION
        The Get-ChessCountryPlayers cmdlet invokes the GET method of the /pub/country/{CountryCode}/players endpoint (Country Players)

        Get the usernames of the players who identify themselves as being in a country.

    .PARAMETER CountryCode
        The 2 letter ISO 3166 country code
        The country code is sent to Chess.com in upper case

    .EXAMPLE
        Get-ChessCountryPlayers -CountryCode 'DE'

        Returns the result of the /pub/country/{CountryCode}/players endpoint

    .EXAMPLE
        'DE' | Get-ChessCountryPlayers

        Sends each value from the pipeline to the /pub/country/{CountryCode}/players endpoint

    .NOTES
        Endpoint : GET /pub/country/{CountryCode}/players

    .LINK
        https://celerium.github.io/Celerium.Chess/site/Country/Get-ChessCountryPlayers.html

    .LINK
        https://www.chess.com/news/view/published-data-api#pubapi-endpoint-country-players
#>

    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true)]
        [ValidatePattern('^[A-Za-z]{2}$')]
        [string]$CountryCode
    )

    begin {

        $FunctionName   = $MyInvocation.InvocationName
        $ParameterName  = $FunctionName + '_Parameters' -replace '-', '_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        $ResourceUri = "/pub/country/$([System.Uri]::EscapeDataString($CountryCode.ToUpperInvariant()))/players"

        $InvokeParams = @{
            Method      = 'GET'
            ResourceUri = $ResourceUri
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-ChessRequest @InvokeParams

    }

    end {}

}
#EndRegion '.\Public\Country\Get-ChessCountryPlayers.ps1' 69
#Region '.\Public\DailyPuzzle\Get-ChessDailyPuzzle.ps1' -1

function Get-ChessDailyPuzzle {
<#
    .SYNOPSIS
        Daily Puzzle

    .DESCRIPTION
        The Get-ChessDailyPuzzle cmdlet invokes the GET method of the /pub/puzzle endpoint (Daily Puzzle)

        Get information about the daily puzzle of Chess.com.

    .EXAMPLE
        Get-ChessDailyPuzzle

        Returns the result of the /pub/puzzle endpoint

    .NOTES
        Endpoint : GET /pub/puzzle

    .LINK
        https://celerium.github.io/Celerium.Chess/site/DailyPuzzle/Get-ChessDailyPuzzle.html

    .LINK
        https://www.chess.com/news/view/published-data-api#pubapi-daily-puzzle
#>

    [CmdletBinding()]
    param ()

    begin {

        $FunctionName   = $MyInvocation.InvocationName
        $ParameterName  = $FunctionName + '_Parameters' -replace '-', '_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        $ResourceUri = "/pub/puzzle"

        $InvokeParams = @{
            Method      = 'GET'
            ResourceUri = $ResourceUri
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-ChessRequest @InvokeParams

    }

    end {}

}
#EndRegion '.\Public\DailyPuzzle\Get-ChessDailyPuzzle.ps1' 56
#Region '.\Public\DailyPuzzle\Get-ChessRandomDailyPuzzle.ps1' -1

function Get-ChessRandomDailyPuzzle {
<#
    .SYNOPSIS
        Random Daily Puzzle

    .DESCRIPTION
        The Get-ChessRandomDailyPuzzle cmdlet invokes the GET method of the /pub/puzzle/random endpoint (Random Daily Puzzle)

        Get information about a randomly picked daily puzzle.

    .EXAMPLE
        Get-ChessRandomDailyPuzzle

        Returns the result of the /pub/puzzle/random endpoint

    .NOTES
        Endpoint : GET /pub/puzzle/random

    .LINK
        https://celerium.github.io/Celerium.Chess/site/DailyPuzzle/Get-ChessRandomDailyPuzzle.html

    .LINK
        https://www.chess.com/news/view/published-data-api#pubapi-random-daily-puzzle
#>

    [CmdletBinding()]
    param ()

    begin {

        $FunctionName   = $MyInvocation.InvocationName
        $ParameterName  = $FunctionName + '_Parameters' -replace '-', '_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        $ResourceUri = "/pub/puzzle/random"

        $InvokeParams = @{
            Method      = 'GET'
            ResourceUri = $ResourceUri
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-ChessRequest @InvokeParams

    }

    end {}

}
#EndRegion '.\Public\DailyPuzzle\Get-ChessRandomDailyPuzzle.ps1' 56
#Region '.\Public\Leaderboards\Get-ChessLeaderboards.ps1' -1

function Get-ChessLeaderboards {
<#
    .SYNOPSIS
        Leaderboards

    .DESCRIPTION
        The Get-ChessLeaderboards cmdlet invokes the GET method of the /pub/leaderboards endpoint (Leaderboards)

        Get the top 50 players of daily games, live games, tactics, and lessons.

    .EXAMPLE
        Get-ChessLeaderboards

        Returns the result of the /pub/leaderboards endpoint

    .NOTES
        Endpoint : GET /pub/leaderboards

    .LINK
        https://celerium.github.io/Celerium.Chess/site/Leaderboards/Get-ChessLeaderboards.html

    .LINK
        https://www.chess.com/news/view/published-data-api#pubapi-leaderboards
#>

    [CmdletBinding()]
    param ()

    begin {

        $FunctionName   = $MyInvocation.InvocationName
        $ParameterName  = $FunctionName + '_Parameters' -replace '-', '_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        $ResourceUri = "/pub/leaderboards"

        $InvokeParams = @{
            Method      = 'GET'
            ResourceUri = $ResourceUri
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-ChessRequest @InvokeParams

    }

    end {}

}
#EndRegion '.\Public\Leaderboards\Get-ChessLeaderboards.ps1' 56
#Region '.\Public\Player\Get-ChessPlayerClubs.ps1' -1

function Get-ChessPlayerClubs {
<#
    .SYNOPSIS
        Player Clubs

    .DESCRIPTION
        The Get-ChessPlayerClubs cmdlet invokes the GET method of the /pub/player/{Username}/clubs endpoint (Player Clubs)

        Get the clubs a player is a member of, with the joined date and the last activity date.

    .PARAMETER Username
        The Chess.com username of the player
        The username is not case sensitive, it is sent to Chess.com in lower case

    .EXAMPLE
        Get-ChessPlayerClubs -Username 'erik'

        Returns the result of the /pub/player/{Username}/clubs endpoint

    .EXAMPLE
        'erik' | Get-ChessPlayerClubs

        Sends each value from the pipeline to the /pub/player/{Username}/clubs endpoint

    .NOTES
        Endpoint : GET /pub/player/{Username}/clubs

    .LINK
        https://celerium.github.io/Celerium.Chess/site/Player/Get-ChessPlayerClubs.html

    .LINK
        https://www.chess.com/news/view/published-data-api#pubapi-endpoint-player-clubs
#>

    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true)]
        [ValidatePattern('^[A-Za-z0-9_-]+$')]
        [string]$Username
    )

    begin {

        $FunctionName   = $MyInvocation.InvocationName
        $ParameterName  = $FunctionName + '_Parameters' -replace '-', '_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        $ResourceUri = "/pub/player/$([System.Uri]::EscapeDataString($Username.ToLowerInvariant()))/clubs"

        $InvokeParams = @{
            Method      = 'GET'
            ResourceUri = $ResourceUri
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-ChessRequest @InvokeParams

    }

    end {}

}
#EndRegion '.\Public\Player\Get-ChessPlayerClubs.ps1' 69
#Region '.\Public\Player\Get-ChessPlayerGameArchivePgn.ps1' -1

function Get-ChessPlayerGameArchivePgn {
<#
    .SYNOPSIS
        Player Game Archive PGN

    .DESCRIPTION
        The Get-ChessPlayerGameArchivePgn cmdlet invokes the GET method of the /pub/player/{Username}/games/{Year}/{Month}/pgn endpoint (Player Game Archive PGN)

        Get all of the games a player finished in a month in the standard multi-game PGN format
        The result is text instead of an object

    .PARAMETER Username
        The Chess.com username of the player
        The username is not case sensitive, it is sent to Chess.com in lower case

    .PARAMETER Year
        The 4 digit year of the archive

    .PARAMETER Month
        The month of the archive
        The month is sent to Chess.com with 2 digits

    .EXAMPLE
        Get-ChessPlayerGameArchivePgn -Username 'erik' -Year 2014 -Month 1

        Returns the result of the /pub/player/{Username}/games/{Year}/{Month}/pgn endpoint

    .EXAMPLE
        'erik' | Get-ChessPlayerGameArchivePgn -Year 2014 -Month 1

        Sends each value from the pipeline to the /pub/player/{Username}/games/{Year}/{Month}/pgn endpoint

    .NOTES
        Endpoint : GET /pub/player/{Username}/games/{Year}/{Month}/pgn

    .LINK
        https://celerium.github.io/Celerium.Chess/site/Player/Get-ChessPlayerGameArchivePgn.html

    .LINK
        https://www.chess.com/news/view/published-data-api#pubapi-endpoint-games-pgn
#>

    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true)]
        [ValidatePattern('^[A-Za-z0-9_-]+$')]
        [string]$Username,

        [Parameter(Mandatory = $true, Position = 1, ValueFromPipelineByPropertyName = $true)]
        [ValidateRange(1000, 9999)]
        [int]$Year,

        [Parameter(Mandatory = $true, Position = 2, ValueFromPipelineByPropertyName = $true)]
        [ValidateRange(1, 12)]
        [int]$Month
    )

    begin {

        $FunctionName   = $MyInvocation.InvocationName
        $ParameterName  = $FunctionName + '_Parameters' -replace '-', '_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        $ResourceUri = "/pub/player/$([System.Uri]::EscapeDataString($Username.ToLowerInvariant()))/games/$Year/$('{0:D2}' -f $Month)/pgn"

        $InvokeParams = @{
            Method      = 'GET'
            ResourceUri = $ResourceUri
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-ChessRequest @InvokeParams

    }

    end {}

}
#EndRegion '.\Public\Player\Get-ChessPlayerGameArchivePgn.ps1' 85
#Region '.\Public\Player\Get-ChessPlayerGameArchives.ps1' -1

function Get-ChessPlayerGameArchives {
<#
    .SYNOPSIS
        Player Game Archives

    .DESCRIPTION
        The Get-ChessPlayerGameArchives cmdlet invokes the GET method of the /pub/player/{Username}/games/archives endpoint (Player Game Archives)

        Get the list of monthly archives that are available for a player.

    .PARAMETER Username
        The Chess.com username of the player
        The username is not case sensitive, it is sent to Chess.com in lower case

    .EXAMPLE
        Get-ChessPlayerGameArchives -Username 'erik'

        Returns the result of the /pub/player/{Username}/games/archives endpoint

    .EXAMPLE
        'erik' | Get-ChessPlayerGameArchives

        Sends each value from the pipeline to the /pub/player/{Username}/games/archives endpoint

    .NOTES
        Endpoint : GET /pub/player/{Username}/games/archives

    .LINK
        https://celerium.github.io/Celerium.Chess/site/Player/Get-ChessPlayerGameArchives.html

    .LINK
        https://www.chess.com/news/view/published-data-api#pubapi-endpoint-games-archive-list
#>

    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true)]
        [ValidatePattern('^[A-Za-z0-9_-]+$')]
        [string]$Username
    )

    begin {

        $FunctionName   = $MyInvocation.InvocationName
        $ParameterName  = $FunctionName + '_Parameters' -replace '-', '_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        $ResourceUri = "/pub/player/$([System.Uri]::EscapeDataString($Username.ToLowerInvariant()))/games/archives"

        $InvokeParams = @{
            Method      = 'GET'
            ResourceUri = $ResourceUri
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-ChessRequest @InvokeParams

    }

    end {}

}
#EndRegion '.\Public\Player\Get-ChessPlayerGameArchives.ps1' 69
#Region '.\Public\Player\Get-ChessPlayerGameMonthlyArchive.ps1' -1

function Get-ChessPlayerGameMonthlyArchive {
<#
    .SYNOPSIS
        Player Game Monthly Archive

    .DESCRIPTION
        The Get-ChessPlayerGameMonthlyArchive cmdlet invokes the GET method of the /pub/player/{Username}/games/{Year}/{Month} endpoint (Player Game Monthly Archive)

        Get the Live and Daily Chess games that a player has finished in a month.

    .PARAMETER Username
        The Chess.com username of the player
        The username is not case sensitive, it is sent to Chess.com in lower case

    .PARAMETER Year
        The 4 digit year of the archive

    .PARAMETER Month
        The month of the archive
        The month is sent to Chess.com with 2 digits

    .EXAMPLE
        Get-ChessPlayerGameMonthlyArchive -Username 'erik' -Year 2014 -Month 1

        Returns the result of the /pub/player/{Username}/games/{Year}/{Month} endpoint

    .EXAMPLE
        'erik' | Get-ChessPlayerGameMonthlyArchive -Year 2014 -Month 1

        Sends each value from the pipeline to the /pub/player/{Username}/games/{Year}/{Month} endpoint

    .NOTES
        Endpoint : GET /pub/player/{Username}/games/{Year}/{Month}

    .LINK
        https://celerium.github.io/Celerium.Chess/site/Player/Get-ChessPlayerGameMonthlyArchive.html

    .LINK
        https://www.chess.com/news/view/published-data-api#pubapi-endpoint-games-archive
#>

    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true)]
        [ValidatePattern('^[A-Za-z0-9_-]+$')]
        [string]$Username,

        [Parameter(Mandatory = $true, Position = 1, ValueFromPipelineByPropertyName = $true)]
        [ValidateRange(1000, 9999)]
        [int]$Year,

        [Parameter(Mandatory = $true, Position = 2, ValueFromPipelineByPropertyName = $true)]
        [ValidateRange(1, 12)]
        [int]$Month
    )

    begin {

        $FunctionName   = $MyInvocation.InvocationName
        $ParameterName  = $FunctionName + '_Parameters' -replace '-', '_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        $ResourceUri = "/pub/player/$([System.Uri]::EscapeDataString($Username.ToLowerInvariant()))/games/$Year/$('{0:D2}' -f $Month)"

        $InvokeParams = @{
            Method      = 'GET'
            ResourceUri = $ResourceUri
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-ChessRequest @InvokeParams

    }

    end {}

}
#EndRegion '.\Public\Player\Get-ChessPlayerGameMonthlyArchive.ps1' 84
#Region '.\Public\Player\Get-ChessPlayerGames.ps1' -1

function Get-ChessPlayerGames {
<#
    .SYNOPSIS
        Player Games

    .DESCRIPTION
        The Get-ChessPlayerGames cmdlet invokes the GET method of the /pub/player/{Username}/games endpoint (Player Games)

        Get the Daily Chess games that a player is currently playing.

    .PARAMETER Username
        The Chess.com username of the player
        The username is not case sensitive, it is sent to Chess.com in lower case

    .EXAMPLE
        Get-ChessPlayerGames -Username 'erik'

        Returns the result of the /pub/player/{Username}/games endpoint

    .EXAMPLE
        'erik' | Get-ChessPlayerGames

        Sends each value from the pipeline to the /pub/player/{Username}/games endpoint

    .NOTES
        Endpoint : GET /pub/player/{Username}/games

    .LINK
        https://celerium.github.io/Celerium.Chess/site/Player/Get-ChessPlayerGames.html

    .LINK
        https://www.chess.com/news/view/published-data-api#pubapi-endpoint-games-current
#>

    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true)]
        [ValidatePattern('^[A-Za-z0-9_-]+$')]
        [string]$Username
    )

    begin {

        $FunctionName   = $MyInvocation.InvocationName
        $ParameterName  = $FunctionName + '_Parameters' -replace '-', '_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        $ResourceUri = "/pub/player/$([System.Uri]::EscapeDataString($Username.ToLowerInvariant()))/games"

        $InvokeParams = @{
            Method      = 'GET'
            ResourceUri = $ResourceUri
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-ChessRequest @InvokeParams

    }

    end {}

}
#EndRegion '.\Public\Player\Get-ChessPlayerGames.ps1' 69
#Region '.\Public\Player\Get-ChessPlayerGamesToMove.ps1' -1

function Get-ChessPlayerGamesToMove {
<#
    .SYNOPSIS
        Player Games to Move

    .DESCRIPTION
        The Get-ChessPlayerGamesToMove cmdlet invokes the GET method of the /pub/player/{Username}/games/to-move endpoint (Player Games to Move)

        Get the Daily Chess games where it is the player's turn to act.

    .PARAMETER Username
        The Chess.com username of the player
        The username is not case sensitive, it is sent to Chess.com in lower case

    .EXAMPLE
        Get-ChessPlayerGamesToMove -Username 'erik'

        Returns the result of the /pub/player/{Username}/games/to-move endpoint

    .EXAMPLE
        'erik' | Get-ChessPlayerGamesToMove

        Sends each value from the pipeline to the /pub/player/{Username}/games/to-move endpoint

    .NOTES
        Endpoint : GET /pub/player/{Username}/games/to-move

    .LINK
        https://celerium.github.io/Celerium.Chess/site/Player/Get-ChessPlayerGamesToMove.html

    .LINK
        https://www.chess.com/news/view/published-data-api#pubapi-endpoint-games-tomove
#>

    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true)]
        [ValidatePattern('^[A-Za-z0-9_-]+$')]
        [string]$Username
    )

    begin {

        $FunctionName   = $MyInvocation.InvocationName
        $ParameterName  = $FunctionName + '_Parameters' -replace '-', '_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        $ResourceUri = "/pub/player/$([System.Uri]::EscapeDataString($Username.ToLowerInvariant()))/games/to-move"

        $InvokeParams = @{
            Method      = 'GET'
            ResourceUri = $ResourceUri
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-ChessRequest @InvokeParams

    }

    end {}

}
#EndRegion '.\Public\Player\Get-ChessPlayerGamesToMove.ps1' 69
#Region '.\Public\Player\Get-ChessPlayerLiveGamesByTimeControl.ps1' -1

function Get-ChessPlayerLiveGamesByTimeControl {
<#
    .SYNOPSIS
        Player Live Games by Time Control

    .DESCRIPTION
        The Get-ChessPlayerLiveGamesByTimeControl cmdlet invokes the GET method of the /pub/player/{Username}/games/live/{BaseTime}/{Increment} endpoint (Player Live Games by Time Control)

        Get the Live Chess games that a player has finished for a time control.

    .PARAMETER Username
        The Chess.com username of the player
        The username is not case sensitive, it is sent to Chess.com in lower case

    .PARAMETER BaseTime
        The base time of the time control in seconds

    .PARAMETER Increment
        The increment of the time control in seconds
        The default value is 0

    .EXAMPLE
        Get-ChessPlayerLiveGamesByTimeControl -Username 'erik' -BaseTime 600

        Returns the result of the /pub/player/{Username}/games/live/{BaseTime}/{Increment} endpoint

    .EXAMPLE
        'erik' | Get-ChessPlayerLiveGamesByTimeControl -BaseTime 600

        Sends each value from the pipeline to the /pub/player/{Username}/games/live/{BaseTime}/{Increment} endpoint

    .NOTES
        Endpoint : GET /pub/player/{Username}/games/live/{BaseTime}/{Increment}

    .LINK
        https://celerium.github.io/Celerium.Chess/site/Player/Get-ChessPlayerLiveGamesByTimeControl.html

    .LINK
        https://www.chess.com/news/view/published-data-api#pubapi-endpoint-games-live
#>

    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true)]
        [ValidatePattern('^[A-Za-z0-9_-]+$')]
        [string]$Username,

        [Parameter(Mandatory = $true, Position = 1, ValueFromPipelineByPropertyName = $true)]
        [ValidateRange(1, [int]::MaxValue)]
        [int]$BaseTime,

        [Parameter(Mandatory = $false, Position = 2, ValueFromPipelineByPropertyName = $true)]
        [ValidateRange(0, [int]::MaxValue)]
        [int]$Increment = 0
    )

    begin {

        $FunctionName   = $MyInvocation.InvocationName
        $ParameterName  = $FunctionName + '_Parameters' -replace '-', '_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        $ResourceUri = "/pub/player/$([System.Uri]::EscapeDataString($Username.ToLowerInvariant()))/games/live/$BaseTime/$Increment"

        $InvokeParams = @{
            Method      = 'GET'
            ResourceUri = $ResourceUri
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-ChessRequest @InvokeParams

    }

    end {}

}
#EndRegion '.\Public\Player\Get-ChessPlayerLiveGamesByTimeControl.ps1' 84
#Region '.\Public\Player\Get-ChessPlayerProfile.ps1' -1

function Get-ChessPlayerProfile {
<#
    .SYNOPSIS
        Player Profile

    .DESCRIPTION
        The Get-ChessPlayerProfile cmdlet invokes the GET method of the /pub/player/{Username} endpoint (Player Profile)

        Get additional details about a player.

    .PARAMETER Username
        The Chess.com username of the player
        The username is not case sensitive, it is sent to Chess.com in lower case

    .EXAMPLE
        Get-ChessPlayerProfile -Username 'erik'

        Returns the result of the /pub/player/{Username} endpoint

    .EXAMPLE
        'erik' | Get-ChessPlayerProfile

        Sends each value from the pipeline to the /pub/player/{Username} endpoint

    .NOTES
        Endpoint : GET /pub/player/{Username}

    .LINK
        https://celerium.github.io/Celerium.Chess/site/Player/Get-ChessPlayerProfile.html

    .LINK
        https://www.chess.com/news/view/published-data-api#pubapi-endpoint-player
#>

    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true)]
        [ValidatePattern('^[A-Za-z0-9_-]+$')]
        [string]$Username
    )

    begin {

        $FunctionName   = $MyInvocation.InvocationName
        $ParameterName  = $FunctionName + '_Parameters' -replace '-', '_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        $ResourceUri = "/pub/player/$([System.Uri]::EscapeDataString($Username.ToLowerInvariant()))"

        $InvokeParams = @{
            Method      = 'GET'
            ResourceUri = $ResourceUri
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-ChessRequest @InvokeParams

    }

    end {}

}
#EndRegion '.\Public\Player\Get-ChessPlayerProfile.ps1' 69
#Region '.\Public\Player\Get-ChessPlayerStats.ps1' -1

function Get-ChessPlayerStats {
<#
    .SYNOPSIS
        Player Stats

    .DESCRIPTION
        The Get-ChessPlayerStats cmdlet invokes the GET method of the /pub/player/{Username}/stats endpoint (Player Stats)

        Get ratings, win/loss, and other stats about a player's game play, tactics, lessons, and Puzzle Rush score.

    .PARAMETER Username
        The Chess.com username of the player
        The username is not case sensitive, it is sent to Chess.com in lower case

    .EXAMPLE
        Get-ChessPlayerStats -Username 'erik'

        Returns the result of the /pub/player/{Username}/stats endpoint

    .EXAMPLE
        'erik' | Get-ChessPlayerStats

        Sends each value from the pipeline to the /pub/player/{Username}/stats endpoint

    .NOTES
        Endpoint : GET /pub/player/{Username}/stats

    .LINK
        https://celerium.github.io/Celerium.Chess/site/Player/Get-ChessPlayerStats.html

    .LINK
        https://www.chess.com/news/view/published-data-api#pubapi-endpoint-player-stats
#>

    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true)]
        [ValidatePattern('^[A-Za-z0-9_-]+$')]
        [string]$Username
    )

    begin {

        $FunctionName   = $MyInvocation.InvocationName
        $ParameterName  = $FunctionName + '_Parameters' -replace '-', '_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        $ResourceUri = "/pub/player/$([System.Uri]::EscapeDataString($Username.ToLowerInvariant()))/stats"

        $InvokeParams = @{
            Method      = 'GET'
            ResourceUri = $ResourceUri
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-ChessRequest @InvokeParams

    }

    end {}

}
#EndRegion '.\Public\Player\Get-ChessPlayerStats.ps1' 69
#Region '.\Public\Player\Get-ChessPlayerTeamMatches.ps1' -1

function Get-ChessPlayerTeamMatches {
<#
    .SYNOPSIS
        Player Team Matches

    .DESCRIPTION
        The Get-ChessPlayerTeamMatches cmdlet invokes the GET method of the /pub/player/{Username}/matches endpoint (Player Team Matches)

        Get the team matches a player has attended, is participating in, or is registered for.

    .PARAMETER Username
        The Chess.com username of the player
        The username is not case sensitive, it is sent to Chess.com in lower case

    .EXAMPLE
        Get-ChessPlayerTeamMatches -Username 'erik'

        Returns the result of the /pub/player/{Username}/matches endpoint

    .EXAMPLE
        'erik' | Get-ChessPlayerTeamMatches

        Sends each value from the pipeline to the /pub/player/{Username}/matches endpoint

    .NOTES
        Endpoint : GET /pub/player/{Username}/matches

    .LINK
        https://celerium.github.io/Celerium.Chess/site/Player/Get-ChessPlayerTeamMatches.html

    .LINK
        https://www.chess.com/news/view/published-data-api#pubapi-endpoint-player-matches
#>

    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true)]
        [ValidatePattern('^[A-Za-z0-9_-]+$')]
        [string]$Username
    )

    begin {

        $FunctionName   = $MyInvocation.InvocationName
        $ParameterName  = $FunctionName + '_Parameters' -replace '-', '_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        $ResourceUri = "/pub/player/$([System.Uri]::EscapeDataString($Username.ToLowerInvariant()))/matches"

        $InvokeParams = @{
            Method      = 'GET'
            ResourceUri = $ResourceUri
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-ChessRequest @InvokeParams

    }

    end {}

}
#EndRegion '.\Public\Player\Get-ChessPlayerTeamMatches.ps1' 69
#Region '.\Public\Player\Get-ChessPlayerTournaments.ps1' -1

function Get-ChessPlayerTournaments {
<#
    .SYNOPSIS
        Player Tournaments

    .DESCRIPTION
        The Get-ChessPlayerTournaments cmdlet invokes the GET method of the /pub/player/{Username}/tournaments endpoint (Player Tournaments)

        Get the tournaments a player is registered for, is attending, or has attended in the past.

    .PARAMETER Username
        The Chess.com username of the player
        The username is not case sensitive, it is sent to Chess.com in lower case

    .EXAMPLE
        Get-ChessPlayerTournaments -Username 'erik'

        Returns the result of the /pub/player/{Username}/tournaments endpoint

    .EXAMPLE
        'erik' | Get-ChessPlayerTournaments

        Sends each value from the pipeline to the /pub/player/{Username}/tournaments endpoint

    .NOTES
        Endpoint : GET /pub/player/{Username}/tournaments

    .LINK
        https://celerium.github.io/Celerium.Chess/site/Player/Get-ChessPlayerTournaments.html

    .LINK
        https://www.chess.com/news/view/published-data-api#pubapi-endpoint-player-tournaments
#>

    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true)]
        [ValidatePattern('^[A-Za-z0-9_-]+$')]
        [string]$Username
    )

    begin {

        $FunctionName   = $MyInvocation.InvocationName
        $ParameterName  = $FunctionName + '_Parameters' -replace '-', '_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        $ResourceUri = "/pub/player/$([System.Uri]::EscapeDataString($Username.ToLowerInvariant()))/tournaments"

        $InvokeParams = @{
            Method      = 'GET'
            ResourceUri = $ResourceUri
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-ChessRequest @InvokeParams

    }

    end {}

}
#EndRegion '.\Public\Player\Get-ChessPlayerTournaments.ps1' 69
#Region '.\Public\Player\Get-ChessTitledPlayers.ps1' -1

function Get-ChessTitledPlayers {
<#
    .SYNOPSIS
        Titled Players

    .DESCRIPTION
        The Get-ChessTitledPlayers cmdlet invokes the GET method of the /pub/titled/{Title} endpoint (Titled Players)

        Get the usernames of all the players with a chess title.

    .PARAMETER Title
        The title abbreviation of the players to list
        Allowed values: GM, WGM, IM, WIM, FM, WFM, NM, WNM, CM, WCM

    .EXAMPLE
        Get-ChessTitledPlayers -Title 'GM'

        Returns the result of the /pub/titled/{Title} endpoint

    .EXAMPLE
        'GM' | Get-ChessTitledPlayers

        Sends each value from the pipeline to the /pub/titled/{Title} endpoint

    .NOTES
        Endpoint : GET /pub/titled/{Title}

    .LINK
        https://celerium.github.io/Celerium.Chess/site/Player/Get-ChessTitledPlayers.html

    .LINK
        https://www.chess.com/news/view/published-data-api#pubapi-endpoint-titled
#>

    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true)]
        [ValidateSet('GM', 'WGM', 'IM', 'WIM', 'FM', 'WFM', 'NM', 'WNM', 'CM', 'WCM')]
        [string]$Title
    )

    begin {

        $FunctionName   = $MyInvocation.InvocationName
        $ParameterName  = $FunctionName + '_Parameters' -replace '-', '_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        $ResourceUri = "/pub/titled/$([System.Uri]::EscapeDataString($Title.ToUpperInvariant()))"

        $InvokeParams = @{
            Method      = 'GET'
            ResourceUri = $ResourceUri
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-ChessRequest @InvokeParams

    }

    end {}

}
#EndRegion '.\Public\Player\Get-ChessTitledPlayers.ps1' 69
#Region '.\Public\PointSystemConfig\Get-ChessPointSystemConfig.ps1' -1

function Get-ChessPointSystemConfig {
<#
    .SYNOPSIS
        Point System Config

    .DESCRIPTION
        The Get-ChessPointSystemConfig cmdlet invokes the GET method of the /pub/point-system-config endpoint (Point System Config)

        Get the point system configuration that is published by Chess.com.

    .EXAMPLE
        Get-ChessPointSystemConfig

        Returns the result of the /pub/point-system-config endpoint

    .NOTES
        Endpoint : GET /pub/point-system-config

    .LINK
        https://celerium.github.io/Celerium.Chess/site/PointSystemConfig/Get-ChessPointSystemConfig.html

    .LINK
        https://www.chess.com/news/view/published-data-api
#>

    [CmdletBinding()]
    param ()

    begin {

        $FunctionName   = $MyInvocation.InvocationName
        $ParameterName  = $FunctionName + '_Parameters' -replace '-', '_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        $ResourceUri = "/pub/point-system-config"

        $InvokeParams = @{
            Method      = 'GET'
            ResourceUri = $ResourceUri
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-ChessRequest @InvokeParams

    }

    end {}

}
#EndRegion '.\Public\PointSystemConfig\Get-ChessPointSystemConfig.ps1' 56
#Region '.\Public\Streamers\Get-ChessStreamers.ps1' -1

function Get-ChessStreamers {
<#
    .SYNOPSIS
        Streamers

    .DESCRIPTION
        The Get-ChessStreamers cmdlet invokes the GET method of the /pub/streamers endpoint (Streamers)

        Get information about the Chess.com streamers.

    .EXAMPLE
        Get-ChessStreamers

        Returns the result of the /pub/streamers endpoint

    .NOTES
        Endpoint : GET /pub/streamers

    .LINK
        https://celerium.github.io/Celerium.Chess/site/Streamers/Get-ChessStreamers.html

    .LINK
        https://www.chess.com/news/view/published-data-api#pubapi-streamers
#>

    [CmdletBinding()]
    param ()

    begin {

        $FunctionName   = $MyInvocation.InvocationName
        $ParameterName  = $FunctionName + '_Parameters' -replace '-', '_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        $ResourceUri = "/pub/streamers"

        $InvokeParams = @{
            Method      = 'GET'
            ResourceUri = $ResourceUri
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-ChessRequest @InvokeParams

    }

    end {}

}
#EndRegion '.\Public\Streamers\Get-ChessStreamers.ps1' 56
#Region '.\Public\TeamMatch\Get-ChessLiveTeamMatchBoardInformation.ps1' -1

function Get-ChessLiveTeamMatchBoardInformation {
<#
    .SYNOPSIS
        Live Team match board information

    .DESCRIPTION
        The Get-ChessLiveTeamMatchBoardInformation cmdlet invokes the GET method of the /pub/match/live/{MatchId}/{Board} endpoint (Live Team match board information)

        Get details about a board of a live team match
        Only in-progress or finished games are included, so there may be one or two games

    .PARAMETER MatchId
        The ID of the team match

    .PARAMETER Board
        The board number of the team match

    .EXAMPLE
        Get-ChessLiveTeamMatchBoardInformation -MatchId 5833 -Board 1

        Returns the result of the /pub/match/live/{MatchId}/{Board} endpoint

    .NOTES
        Endpoint : GET /pub/match/live/{MatchId}/{Board}

    .LINK
        https://celerium.github.io/Celerium.Chess/site/TeamMatch/Get-ChessLiveTeamMatchBoardInformation.html

    .LINK
        https://www.chess.com/news/view/published-data-api#pubapi-endpoint-matches-live
#>

    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipelineByPropertyName = $true)]
        [ValidateRange(1, [int]::MaxValue)]
        [int]$MatchId,

        [Parameter(Mandatory = $true, Position = 1, ValueFromPipelineByPropertyName = $true)]
        [ValidateRange(1, [int]::MaxValue)]
        [int]$Board
    )

    begin {

        $FunctionName   = $MyInvocation.InvocationName
        $ParameterName  = $FunctionName + '_Parameters' -replace '-', '_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        $ResourceUri = "/pub/match/live/$MatchId/$Board"

        $InvokeParams = @{
            Method      = 'GET'
            ResourceUri = $ResourceUri
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-ChessRequest @InvokeParams

    }

    end {}

}
#EndRegion '.\Public\TeamMatch\Get-ChessLiveTeamMatchBoardInformation.ps1' 71
#Region '.\Public\TeamMatch\Get-ChessLiveTeamMatchInformation.ps1' -1

function Get-ChessLiveTeamMatchInformation {
<#
    .SYNOPSIS
        Live Team match information

    .DESCRIPTION
        The Get-ChessLiveTeamMatchInformation cmdlet invokes the GET method of the /pub/match/live/{MatchId} endpoint (Live Team match information)

        Get details about a live team match and the players playing that match
        After the match is finished each player has a link to their stats endpoint

    .PARAMETER MatchId
        The ID of the team match

    .EXAMPLE
        Get-ChessLiveTeamMatchInformation -MatchId 5833

        Returns the result of the /pub/match/live/{MatchId} endpoint

    .NOTES
        Endpoint : GET /pub/match/live/{MatchId}

    .LINK
        https://celerium.github.io/Celerium.Chess/site/TeamMatch/Get-ChessLiveTeamMatchInformation.html

    .LINK
        https://www.chess.com/news/view/published-data-api#pubapi-endpoint-matches-live
#>

    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipelineByPropertyName = $true)]
        [ValidateRange(1, [int]::MaxValue)]
        [int]$MatchId
    )

    begin {

        $FunctionName   = $MyInvocation.InvocationName
        $ParameterName  = $FunctionName + '_Parameters' -replace '-', '_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        $ResourceUri = "/pub/match/live/$MatchId"

        $InvokeParams = @{
            Method      = 'GET'
            ResourceUri = $ResourceUri
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-ChessRequest @InvokeParams

    }

    end {}

}
#EndRegion '.\Public\TeamMatch\Get-ChessLiveTeamMatchInformation.ps1' 64
#Region '.\Public\TeamMatch\Get-ChessTeamMatchBoardInformation.ps1' -1

function Get-ChessTeamMatchBoardInformation {
<#
    .SYNOPSIS
        Team match board information

    .DESCRIPTION
        The Get-ChessTeamMatchBoardInformation cmdlet invokes the GET method of the /pub/match/{MatchId}/{Board} endpoint (Team match board information)

        Get details about a board of a daily team match
        Only in-progress or finished games are included, so there may be one or two games

    .PARAMETER MatchId
        The ID of the team match

    .PARAMETER Board
        The board number of the team match

    .EXAMPLE
        Get-ChessTeamMatchBoardInformation -MatchId 53 -Board 1

        Returns the result of the /pub/match/{MatchId}/{Board} endpoint

    .NOTES
        Endpoint : GET /pub/match/{MatchId}/{Board}

    .LINK
        https://celerium.github.io/Celerium.Chess/site/TeamMatch/Get-ChessTeamMatchBoardInformation.html

    .LINK
        https://www.chess.com/news/view/published-data-api#pubapi-endpoint-match-board
#>

    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipelineByPropertyName = $true)]
        [ValidateRange(1, [int]::MaxValue)]
        [int]$MatchId,

        [Parameter(Mandatory = $true, Position = 1, ValueFromPipelineByPropertyName = $true)]
        [ValidateRange(1, [int]::MaxValue)]
        [int]$Board
    )

    begin {

        $FunctionName   = $MyInvocation.InvocationName
        $ParameterName  = $FunctionName + '_Parameters' -replace '-', '_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        $ResourceUri = "/pub/match/$MatchId/$Board"

        $InvokeParams = @{
            Method      = 'GET'
            ResourceUri = $ResourceUri
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-ChessRequest @InvokeParams

    }

    end {}

}
#EndRegion '.\Public\TeamMatch\Get-ChessTeamMatchBoardInformation.ps1' 71
#Region '.\Public\TeamMatch\Get-ChessTeamMatchInformation.ps1' -1

function Get-ChessTeamMatchInformation {
<#
    .SYNOPSIS
        Team match information

    .DESCRIPTION
        The Get-ChessTeamMatchInformation cmdlet invokes the GET method of the /pub/match/{MatchId} endpoint (Team match information)

        Get details about a daily team match and the players playing that match
        After the match is finished each player has a link to their stats endpoint

    .PARAMETER MatchId
        The ID of the team match

    .EXAMPLE
        Get-ChessTeamMatchInformation -MatchId 53

        Returns the result of the /pub/match/{MatchId} endpoint

    .NOTES
        Endpoint : GET /pub/match/{MatchId}

    .LINK
        https://celerium.github.io/Celerium.Chess/site/TeamMatch/Get-ChessTeamMatchInformation.html

    .LINK
        https://www.chess.com/news/view/published-data-api#pubapi-endpoint-match-profile
#>

    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipelineByPropertyName = $true)]
        [ValidateRange(1, [int]::MaxValue)]
        [int]$MatchId
    )

    begin {

        $FunctionName   = $MyInvocation.InvocationName
        $ParameterName  = $FunctionName + '_Parameters' -replace '-', '_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        $ResourceUri = "/pub/match/$MatchId"

        $InvokeParams = @{
            Method      = 'GET'
            ResourceUri = $ResourceUri
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-ChessRequest @InvokeParams

    }

    end {}

}
#EndRegion '.\Public\TeamMatch\Get-ChessTeamMatchInformation.ps1' 64
#Region '.\Public\Tournament\Get-ChessTournamentInformation.ps1' -1

function Get-ChessTournamentInformation {
<#
    .SYNOPSIS
        Tournament information

    .DESCRIPTION
        The Get-ChessTournamentInformation cmdlet invokes the GET method of the /pub/tournament/{TournamentId} endpoint (Tournament information)

        Get details about a daily, live, or arena tournament.

    .PARAMETER TournamentId
        The url ID of the tournament
        This is the last part of the tournament url, such as -33rd-chesscom-quick-knockouts-1401-1600

    .EXAMPLE
        Get-ChessTournamentInformation -TournamentId '-33rd-chesscom-quick-knockouts-1401-1600'

        Returns the result of the /pub/tournament/{TournamentId} endpoint

    .EXAMPLE
        '-33rd-chesscom-quick-knockouts-1401-1600' | Get-ChessTournamentInformation

        Sends each value from the pipeline to the /pub/tournament/{TournamentId} endpoint

    .NOTES
        Endpoint : GET /pub/tournament/{TournamentId}

    .LINK
        https://celerium.github.io/Celerium.Chess/site/Tournament/Get-ChessTournamentInformation.html

    .LINK
        https://www.chess.com/news/view/published-data-api#pubapi-endpoint-tournament-profile
#>

    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true)]
        [ValidatePattern('^[A-Za-z0-9_-]+$')]
        [string]$TournamentId
    )

    begin {

        $FunctionName   = $MyInvocation.InvocationName
        $ParameterName  = $FunctionName + '_Parameters' -replace '-', '_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        $ResourceUri = "/pub/tournament/$([System.Uri]::EscapeDataString($TournamentId))"

        $InvokeParams = @{
            Method      = 'GET'
            ResourceUri = $ResourceUri
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-ChessRequest @InvokeParams

    }

    end {}

}
#EndRegion '.\Public\Tournament\Get-ChessTournamentInformation.ps1' 69
#Region '.\Public\Tournament\Get-ChessTournamentRoundGroupInformation.ps1' -1

function Get-ChessTournamentRoundGroupInformation {
<#
    .SYNOPSIS
        Tournament round group information

    .DESCRIPTION
        The Get-ChessTournamentRoundGroupInformation cmdlet invokes the GET method of the /pub/tournament/{TournamentId}/{Round}/{Group} endpoint (Tournament round group information)

        Get details about a group of a tournament round, its players, and its games.

    .PARAMETER TournamentId
        The url ID of the tournament
        This is the last part of the tournament url, such as -33rd-chesscom-quick-knockouts-1401-1600

    .PARAMETER Round
        The round of the tournament

    .PARAMETER Group
        The group of the tournament round

    .EXAMPLE
        Get-ChessTournamentRoundGroupInformation -TournamentId '-33rd-chesscom-quick-knockouts-1401-1600' -Round 1 -Group 1

        Returns the result of the /pub/tournament/{TournamentId}/{Round}/{Group} endpoint

    .EXAMPLE
        '-33rd-chesscom-quick-knockouts-1401-1600' | Get-ChessTournamentRoundGroupInformation -Round 1 -Group 1

        Sends each value from the pipeline to the /pub/tournament/{TournamentId}/{Round}/{Group} endpoint

    .NOTES
        Endpoint : GET /pub/tournament/{TournamentId}/{Round}/{Group}

    .LINK
        https://celerium.github.io/Celerium.Chess/site/Tournament/Get-ChessTournamentRoundGroupInformation.html

    .LINK
        https://www.chess.com/news/view/published-data-api#pubapi-endpoint-tournament-round-group
#>

    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true)]
        [ValidatePattern('^[A-Za-z0-9_-]+$')]
        [string]$TournamentId,

        [Parameter(Mandatory = $true, Position = 1, ValueFromPipelineByPropertyName = $true)]
        [ValidateRange(1, [int]::MaxValue)]
        [int]$Round,

        [Parameter(Mandatory = $true, Position = 2, ValueFromPipelineByPropertyName = $true)]
        [ValidateRange(1, [int]::MaxValue)]
        [int]$Group
    )

    begin {

        $FunctionName   = $MyInvocation.InvocationName
        $ParameterName  = $FunctionName + '_Parameters' -replace '-', '_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        $ResourceUri = "/pub/tournament/$([System.Uri]::EscapeDataString($TournamentId))/$Round/$Group"

        $InvokeParams = @{
            Method      = 'GET'
            ResourceUri = $ResourceUri
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-ChessRequest @InvokeParams

    }

    end {}

}
#EndRegion '.\Public\Tournament\Get-ChessTournamentRoundGroupInformation.ps1' 83
#Region '.\Public\Tournament\Get-ChessTournamentRoundInformation.ps1' -1

function Get-ChessTournamentRoundInformation {
<#
    .SYNOPSIS
        Tournament round information

    .DESCRIPTION
        The Get-ChessTournamentRoundInformation cmdlet invokes the GET method of the /pub/tournament/{TournamentId}/{Round} endpoint (Tournament round information)

        Get details about a round of a tournament.

    .PARAMETER TournamentId
        The url ID of the tournament
        This is the last part of the tournament url, such as -33rd-chesscom-quick-knockouts-1401-1600

    .PARAMETER Round
        The round of the tournament

    .EXAMPLE
        Get-ChessTournamentRoundInformation -TournamentId '-33rd-chesscom-quick-knockouts-1401-1600' -Round 1

        Returns the result of the /pub/tournament/{TournamentId}/{Round} endpoint

    .EXAMPLE
        '-33rd-chesscom-quick-knockouts-1401-1600' | Get-ChessTournamentRoundInformation -Round 1

        Sends each value from the pipeline to the /pub/tournament/{TournamentId}/{Round} endpoint

    .NOTES
        Endpoint : GET /pub/tournament/{TournamentId}/{Round}

    .LINK
        https://celerium.github.io/Celerium.Chess/site/Tournament/Get-ChessTournamentRoundInformation.html

    .LINK
        https://www.chess.com/news/view/published-data-api#pubapi-endpoint-tournament-round
#>

    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true)]
        [ValidatePattern('^[A-Za-z0-9_-]+$')]
        [string]$TournamentId,

        [Parameter(Mandatory = $true, Position = 1, ValueFromPipelineByPropertyName = $true)]
        [ValidateRange(1, [int]::MaxValue)]
        [int]$Round
    )

    begin {

        $FunctionName   = $MyInvocation.InvocationName
        $ParameterName  = $FunctionName + '_Parameters' -replace '-', '_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        $ResourceUri = "/pub/tournament/$([System.Uri]::EscapeDataString($TournamentId))/$Round"

        $InvokeParams = @{
            Method      = 'GET'
            ResourceUri = $ResourceUri
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-ChessRequest @InvokeParams

    }

    end {}

}
#EndRegion '.\Public\Tournament\Get-ChessTournamentRoundInformation.ps1' 76

