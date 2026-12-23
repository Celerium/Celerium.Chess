---
document type: cmdlet
external help file: Celerium.Chess-Help.xml
grand_parent: Player
HelpUri: https://celerium.github.io/Celerium.Chess/site/Player/Get-ChessPlayerClubs.html
Locale: en-US
Module Name: Celerium.Chess
parent: GET
PlatyPS schema version: 2024-05-01
title: Get-ChessPlayerClubs
---

# Get-ChessPlayerClubs

## SYNOPSIS

Player Clubs

## SYNTAX

### __AllParameterSets

```
Get-ChessPlayerClubs [-Username] <string> [<CommonParameters>]
```

## ALIASES

This cmdlet has the following aliases,
  - None

## DESCRIPTION

The Get-ChessPlayerClubs cmdlet invokes the GET method of the /pub/player/{Username}/clubs endpoint (Player Clubs)

Get the clubs a player is a member of, with the joined date and the last activity date.

## EXAMPLES

### EXAMPLE 1

```powershell
Get-ChessPlayerClubs -Username 'erik'
```

Returns the result of the /pub/player/{Username}/clubs endpoint

### EXAMPLE 2

```powershell
'erik' | Get-ChessPlayerClubs
```

Sends each value from the pipeline to the /pub/player/{Username}/clubs endpoint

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

Endpoint : GET /pub/player/{Username}/clubs


## RELATED LINKS

- [](https://celerium.github.io/Celerium.Chess/site/Player/Get-ChessPlayerClubs.html)
- [](https://www.chess.com/news/view/published-data-api#pubapi-endpoint-player-clubs)
