---
document type: cmdlet
external help file: Celerium.Chess-Help.xml
grand_parent: Internal
HelpUri: https://celerium.github.io/Celerium.Chess/site/Internal/Export-ChessModuleSettings.html
Locale: en-US
Module Name: Celerium.Chess
parent: PUT
PlatyPS schema version: 2024-05-01
title: Export-ChessModuleSettings
---

# Export-ChessModuleSettings

## SYNOPSIS

Exports the Chess.com base URI & contact configuration information to file

## SYNTAX

### __AllParameterSets

```
Export-ChessModuleSettings [[-ChessConfigPath] <string>] [[-ChessConfigFile] <string>] [-WhatIf]
 [-Confirm] [<CommonParameters>]
```

## ALIASES

This cmdlet has the following aliases,
  - None

## DESCRIPTION

The Export-ChessModuleSettings cmdlet exports the Chess.com base URI & the
user agent contact information to a configuration file

The Chess.com published data API does not require authentication so the
configuration file does not contain any secrets

## EXAMPLES

### EXAMPLE 1

```powershell
Export-ChessModuleSettings
```

Validates that the base URI is set then exports the values to the
current user's Chess.com configuration file located at:
    $HOME\Celerium.Chess\config.psd1

### EXAMPLE 2

```powershell
Export-ChessModuleSettings -ChessConfigPath C:\Celerium.Chess -ChessConfigFile MyConfig.psd1
```

Validates that the base URI is set then exports the values to the
Chess.com configuration file located at:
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

Define the location to store the Chess.com configuration file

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

### -Confirm

Prompts you for confirmation before running the cmdlet.

```yaml
Type: System.Management.Automation.SwitchParameter
DefaultValue: ''
SupportsWildcards: false
Aliases:
- cf
ParameterSets:
- Name: (All)
  Position: Named
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -WhatIf

Runs the command in a mode that only reports what would happen without performing the actions.

```yaml
Type: System.Management.Automation.SwitchParameter
DefaultValue: ''
SupportsWildcards: false
Aliases:
- wi
ParameterSets:
- Name: (All)
  Position: Named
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

- [](https://celerium.github.io/Celerium.Chess/site/Internal/Export-ChessModuleSettings.html)
