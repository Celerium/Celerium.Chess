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
