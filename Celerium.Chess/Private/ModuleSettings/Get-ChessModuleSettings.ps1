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
