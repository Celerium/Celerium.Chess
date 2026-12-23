---
document type: cmdlet
external help file: Celerium.Chess-Help.xml
grand_parent: Club
HelpUri: https://celerium.github.io/Celerium.Chess/site/Club/Get-ChessClubTeamMatches.html
Locale: en-US
Module Name: Celerium.Chess
parent: GET
PlatyPS schema version: 2024-05-01
title: Get-ChessClubTeamMatches
---

# Get-ChessClubTeamMatches

## SYNOPSIS

Club Team Matches

## SYNTAX

### __AllParameterSets

```
Get-ChessClubTeamMatches [-ClubId] <string> [<CommonParameters>]
```

## ALIASES

This cmdlet has the following aliases,
  - None

## DESCRIPTION

The Get-ChessClubTeamMatches cmdlet invokes the GET method of the /pub/club/{ClubId}/matches endpoint (Club Team Matches)

Get the daily and club matches of a club grouped by status (registered, in progress, finished).

## EXAMPLES

### EXAMPLE 1

```powershell
Get-ChessClubTeamMatches -ClubId 'pro-chess-league-late-qualifier'
```

Returns the result of the /pub/club/{ClubId}/matches endpoint

### EXAMPLE 2

```powershell
'pro-chess-league-late-qualifier' | Get-ChessClubTeamMatches
```

Sends each value from the pipeline to the /pub/club/{ClubId}/matches endpoint

## PARAMETERS

### -ClubId

The url ID of the club
This is the last part of the club url, such as pro-chess-league-late-qualifier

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

Endpoint : GET /pub/club/{ClubId}/matches


## RELATED LINKS

- [](https://celerium.github.io/Celerium.Chess/site/Club/Get-ChessClubTeamMatches.html)
- [](https://www.chess.com/news/view/published-data-api#pubapi-endpoint-club-matches)
