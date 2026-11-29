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
