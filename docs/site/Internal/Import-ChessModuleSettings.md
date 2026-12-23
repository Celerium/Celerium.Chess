---
document type: cmdlet
external help file: Celerium.Chess-Help.xml
grand_parent: Internal
HelpUri: https://celerium.github.io/Celerium.Chess/site/Internal/Import-ChessModuleSettings.html
Locale: en-US
Module Name: Celerium.Chess
parent: PUT
PlatyPS schema version: 2024-05-01
title: Import-ChessModuleSettings
---

# Import-ChessModuleSettings

## SYNOPSIS

Imports the Chess.com base URI & contact configuration information to the current session

## SYNTAX

### __AllParameterSets

```
Import-ChessModuleSettings [[-ChessConfigPath] <string>] [[-ChessConfigFile] <string>]
 [<CommonParameters>]
```

## ALIASES

This cmdlet has the following aliases,
  - None

## DESCRIPTION

The Import-ChessModuleSettings cmdlet sets the default Chess.com base URI (https://api.chess.com)
and user agent, then imports the values stored in the Chess.com configuration file
to the current session

The CHESS_BASE_URI & CHESS_CONTACT environment variables are also supported and
take precedence over the values stored in the configuration file

This cmdlet runs automatically when the module is imported

## EXAMPLES

### EXAMPLE 1

```powershell
Import-ChessModuleSettings
```

Sets the defaults and imports the configuration file created with Export-ChessModuleSettings
if it exists

### EXAMPLE 2

```powershell
Import-ChessModuleSettings -ChessConfigPath C:\Celerium.Chess -ChessConfigFile MyConfig.psd1
```

Sets the defaults and imports the configuration file located at:
    C:\Celerium.Chess\MyConfig.psd1

## PARAMETERS

### -ChessConfigFile

Define the name of the Chess.com configuration file

By default the configuration file is named:
    config.psd1

```yaml
Type: System.String
DefaultValue: config.psd1
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: (All)
  Position: 1
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -ChessConfigPath

Define the location of the Chess.com configuration file

By default the configuration file is stored in the following location:
    Windows         : $HOME\Celerium.Chess
    Linux & macOS   : $HOME/.Celerium.Chess

```yaml
Type: System.String
DefaultValue: $(Join-Path -Path $HOME -ChildPath $(if ($IsWindows -or $PSEdition -eq 'Desktop') { 'Celerium.Chess' } else { '.Celerium.Chess' }))
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: (All)
  Position: 0
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### CommonParameters

This cmdlet supports the common parameters: -Debug, -ErrorAction, -ErrorVariable,
-InformationAction, -InformationVariable, -OutBuffer, -OutVariable, -PipelineVariable,
-ProgressAction, -Verbose, -WarningAction, and -WarningVariable. For more information, see
[about_CommonParameters](https://go.microsoft.com/fwlink/?LinkID=113216).

## INPUTS

## OUTPUTS

## NOTES

N/A


## RELATED LINKS

- [](https://celerium.github.io/Celerium.Chess/site/Internal/Import-ChessModuleSettings.html)
