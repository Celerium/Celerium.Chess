---
document type: cmdlet
external help file: Celerium.Chess-Help.xml
grand_parent: Player
HelpUri: https://celerium.github.io/Celerium.Chess/site/Player/Get-ChessTitledPlayers.html
Locale: en-US
Module Name: Celerium.Chess
parent: GET
PlatyPS schema version: 2024-05-01
title: Get-ChessTitledPlayers
---

# Get-ChessTitledPlayers

## SYNOPSIS

Titled Players

## SYNTAX

### __AllParameterSets

```
Get-ChessTitledPlayers [-Title] <string> [<CommonParameters>]
```

## ALIASES

This cmdlet has the following aliases,
  - None

## DESCRIPTION

The Get-ChessTitledPlayers cmdlet invokes the GET method of the /pub/titled/{Title} endpoint (Titled Players)

Get the usernames of all the players with a chess title.

## EXAMPLES

### EXAMPLE 1

```powershell
Get-ChessTitledPlayers -Title 'GM'
```

Returns the result of the /pub/titled/{Title} endpoint

### EXAMPLE 2

```powershell
'GM' | Get-ChessTitledPlayers
```

Sends each value from the pipeline to the /pub/titled/{Title} endpoint

## PARAMETERS

### -Title

The title abbreviation of the players to list
Allowed values: GM, WGM, IM, WIM, FM, WFM, NM, WNM, CM, WCM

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
  ValueFromPipelineByPropertyName: true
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

Endpoint : GET /pub/titled/{Title}


## RELATED LINKS

- [](https://celerium.github.io/Celerium.Chess/site/Player/Get-ChessTitledPlayers.html)
- [](https://www.chess.com/news/view/published-data-api#pubapi-endpoint-titled)
