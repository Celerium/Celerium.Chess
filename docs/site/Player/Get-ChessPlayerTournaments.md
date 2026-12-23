---
document type: cmdlet
external help file: Celerium.Chess-Help.xml
grand_parent: Player
HelpUri: https://celerium.github.io/Celerium.Chess/site/Player/Get-ChessPlayerTournaments.html
Locale: en-US
Module Name: Celerium.Chess
parent: GET
PlatyPS schema version: 2024-05-01
title: Get-ChessPlayerTournaments
---

# Get-ChessPlayerTournaments

## SYNOPSIS

Player Tournaments

## SYNTAX

### __AllParameterSets

```
Get-ChessPlayerTournaments [-Username] <string> [<CommonParameters>]
```

## ALIASES

This cmdlet has the following aliases,
  - None

## DESCRIPTION

The Get-ChessPlayerTournaments cmdlet invokes the GET method of the /pub/player/{Username}/tournaments endpoint (Player Tournaments)

Get the tournaments a player is registered for, is attending, or has attended in the past.

## EXAMPLES

### EXAMPLE 1

```powershell
Get-ChessPlayerTournaments -Username 'erik'
```

Returns the result of the /pub/player/{Username}/tournaments endpoint

### EXAMPLE 2

```powershell
'erik' | Get-ChessPlayerTournaments
```

Sends each value from the pipeline to the /pub/player/{Username}/tournaments endpoint

## PARAMETERS

### -Username

The Chess.com username of the player
The username is not case sensitive, it is sent to Chess.com in lower case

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

Endpoint : GET /pub/player/{Username}/tournaments


## RELATED LINKS

- [](https://celerium.github.io/Celerium.Chess/site/Player/Get-ChessPlayerTournaments.html)
- [](https://www.chess.com/news/view/published-data-api#pubapi-endpoint-player-tournaments)
