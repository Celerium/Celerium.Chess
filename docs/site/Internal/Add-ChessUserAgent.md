---
document type: cmdlet
external help file: Celerium.Chess-Help.xml
grand_parent: Internal
HelpUri: https://celerium.github.io/Celerium.Chess/site/Internal/Add-ChessUserAgent.html
Locale: en-US
Module Name: Celerium.Chess
parent: PUT
PlatyPS schema version: 2024-05-01
title: Add-ChessUserAgent
---

# Add-ChessUserAgent

## SYNOPSIS

Sets the user agent used for the Chess.com API connection

## SYNTAX

### __AllParameterSets

```
Add-ChessUserAgent [[-Contact] <string>] [<CommonParameters>]
```

## ALIASES

This cmdlet has the following aliases,
  - Set-ChessUserAgent

## DESCRIPTION

The Add-ChessUserAgent cmdlet builds the user agent that is sent with every API call

Chess.com recommends that every application sends a recognizable user agent that
contains contact information.
If abnormal or suspicious activity is detected Chess.com
will try to contact the owner of the application before blocking it

The default user agent is set when the module is imported and does not contain contact information

## EXAMPLES

### EXAMPLE 1

```powershell
Add-ChessUserAgent -Contact 'me@example.com'
```

The user agent will be similar to:
    Celerium.Chess/1.1.0 (PowerShell/7.5.0; Windows; contact: me@example.com)

### EXAMPLE 2

```powershell
Add-ChessUserAgent
```

Resets the user agent to the default without any contact information

## PARAMETERS

### -Contact

Contact information that is added to the user agent such as an email address or a username

Example: me@example.com

```yaml
Type: System.String
DefaultValue: ''
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: (All)
  Position: 0
  IsRequired: false
  ValueFromPipeline: true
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

### System.String

{{ Fill in the Description }}

## OUTPUTS

## NOTES

N/A


## RELATED LINKS

- [](https://celerium.github.io/Celerium.Chess/site/Internal/Add-ChessUserAgent.html)
