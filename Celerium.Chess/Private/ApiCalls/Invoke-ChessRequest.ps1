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
