---
document type: cmdlet
external help file: Celerium.Chess-Help.xml
grand_parent: TeamMatch
HelpUri: https://celerium.github.io/Celerium.Chess/site/TeamMatch/Get-ChessLiveTeamMatchBoardInformation.html
Locale: en-US
Module Name: Celerium.Chess
parent: GET
PlatyPS schema version: 2024-05-01
title: Get-ChessLiveTeamMatchBoardInformation
---

# Get-ChessLiveTeamMatchBoardInformation

## SYNOPSIS

Live Team match board information

## SYNTAX

### __AllParameterSets

```
Get-ChessLiveTeamMatchBoardInformation [-MatchId] <int> [-Board] <int> [<CommonParameters>]
```

## ALIASES

This cmdlet has the following aliases,
  - None

## DESCRIPTION

The Get-ChessLiveTeamMatchBoardInformation cmdlet invokes the GET method of the /pub/match/live/{MatchId}/{Board} endpoint (Live Team match board information)

Get details about a board of a live team match
Only in-progress or finished games are included, so there may be one or two games

## EXAMPLES

### EXAMPLE 1

```powershell
Get-ChessLiveTeamMatchBoardInformation -MatchId 5833 -Board 1
```

Returns the result of the /pub/match/live/{MatchId}/{Board} endpoint

## PARAMETERS

### -Board

The board number of the team match

```yaml
Type: System.Int32
DefaultValue: 0
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: (All)
  Position: 1
  IsRequired: true
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: true
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -MatchId

The ID of the team match

```yaml
Type: System.Int32
DefaultValue: 0
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: (All)
  Position: 0
  IsRequired: true
  ValueFromPipeline: false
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

### System.Int32

{{ Fill in the Description }}

## OUTPUTS

## NOTES

Endpoint : GET /pub/match/live/{MatchId}/{Board}


## RELATED LINKS

- [](https://celerium.github.io/Celerium.Chess/site/TeamMatch/Get-ChessLiveTeamMatchBoardInformation.html)
- [](https://www.chess.com/news/view/published-data-api#pubapi-endpoint-matches-live)
