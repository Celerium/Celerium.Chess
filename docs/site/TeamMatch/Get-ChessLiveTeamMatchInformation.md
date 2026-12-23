---
document type: cmdlet
external help file: Celerium.Chess-Help.xml
grand_parent: TeamMatch
HelpUri: https://celerium.github.io/Celerium.Chess/site/TeamMatch/Get-ChessLiveTeamMatchInformation.html
Locale: en-US
Module Name: Celerium.Chess
parent: GET
PlatyPS schema version: 2024-05-01
title: Get-ChessLiveTeamMatchInformation
---

# Get-ChessLiveTeamMatchInformation

## SYNOPSIS

Live Team match information

## SYNTAX

### __AllParameterSets

```
Get-ChessLiveTeamMatchInformation [-MatchId] <int> [<CommonParameters>]
```

## ALIASES

This cmdlet has the following aliases,
  - None

## DESCRIPTION

The Get-ChessLiveTeamMatchInformation cmdlet invokes the GET method of the /pub/match/live/{MatchId} endpoint (Live Team match information)

Get details about a live team match and the players playing that match
After the match is finished each player has a link to their stats endpoint

## EXAMPLES

### EXAMPLE 1

```powershell
Get-ChessLiveTeamMatchInformation -MatchId 5833
```

Returns the result of the /pub/match/live/{MatchId} endpoint

## PARAMETERS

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

Endpoint : GET /pub/match/live/{MatchId}


## RELATED LINKS

- [](https://celerium.github.io/Celerium.Chess/site/TeamMatch/Get-ChessLiveTeamMatchInformation.html)
- [](https://www.chess.com/news/view/published-data-api#pubapi-endpoint-matches-live)
