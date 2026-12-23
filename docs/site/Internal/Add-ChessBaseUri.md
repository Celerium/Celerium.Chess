---
document type: cmdlet
external help file: Celerium.Chess-Help.xml
grand_parent: Internal
HelpUri: https://celerium.github.io/Celerium.Chess/site/Internal/Add-ChessBaseUri.html
Locale: en-US
Module Name: Celerium.Chess
parent: PUT
PlatyPS schema version: 2024-05-01
title: Add-ChessBaseUri
---

# Add-ChessBaseUri

## SYNOPSIS

Sets the base URI for the Chess.com API connection

## SYNTAX

### __AllParameterSets

```
Add-ChessBaseUri [-BaseUri] <string> [<CommonParameters>]
```

## ALIASES

This cmdlet has the following aliases,
  - Set-ChessBaseUri

## DESCRIPTION

The Add-ChessBaseUri cmdlet sets the base URI which is used
to construct the full URI for all API calls

Only the scheme and host are kept, the API paths such as /pub/player
are added by each function

The default base URI (https://api.chess.com) is set when the module is imported

## EXAMPLES

### EXAMPLE 1

```powershell
Add-ChessBaseUri -BaseUri 'https://api.chess.com'
```

The base URI will use https://api.chess.com

### EXAMPLE 2

```powershell
'https://api.chess.com/pub/player/erik' | Add-ChessBaseUri
```

The base URI is passed in from the pipeline and only the scheme & host are kept
https://api.chess.com

## PARAMETERS

### -BaseUri

Sets the base URI for the Chess.com API connection

The base URI must be an absolute https url

Example: https://api.chess.com

```yaml
Type: System.String
DefaultValue: ''
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: (All)
  Position: 0
  IsRequired: true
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

- [](https://celerium.github.io/Celerium.Chess/site/Internal/Add-ChessBaseUri.html)
