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
