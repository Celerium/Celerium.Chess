---
document type: cmdlet
external help file: Celerium.Chess-Help.xml
grand_parent: Player
HelpUri: https://celerium.github.io/Celerium.Chess/site/Player/Get-ChessPlayerTeamMatches.html
Locale: en-US
Module Name: Celerium.Chess
parent: GET
PlatyPS schema version: 2024-05-01
title: Get-ChessPlayerTeamMatches
---

# Get-ChessPlayerTeamMatches

## SYNOPSIS

Player Team Matches

## SYNTAX

### __AllParameterSets

```
Get-ChessPlayerTeamMatches [-Username] <string> [<CommonParameters>]
```

## ALIASES

This cmdlet has the following aliases,
  - None

## DESCRIPTION

The Get-ChessPlayerTeamMatches cmdlet invokes the GET method of the /pub/player/{Username}/matches endpoint (Player Team Matches)

Get the team matches a player has attended, is participating in, or is registered for.

## EXAMPLES

### EXAMPLE 1

```powershell
Get-ChessPlayerTeamMatches -Username 'erik'
```

Returns the result of the /pub/player/{Username}/matches endpoint

### EXAMPLE 2

```powershell
'erik' | Get-ChessPlayerTeamMatches
```

Sends each value from the pipeline to the /pub/player/{Username}/matches endpoint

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

Endpoint : GET /pub/player/{Username}/matches


## RELATED LINKS

- [](https://celerium.github.io/Celerium.Chess/site/Player/Get-ChessPlayerTeamMatches.html)
- [](https://www.chess.com/news/view/published-data-api#pubapi-endpoint-player-matches)
