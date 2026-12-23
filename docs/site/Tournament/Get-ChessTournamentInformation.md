---
document type: cmdlet
external help file: Celerium.Chess-Help.xml
grand_parent: Tournament
HelpUri: https://celerium.github.io/Celerium.Chess/site/Tournament/Get-ChessTournamentInformation.html
Locale: en-US
Module Name: Celerium.Chess
parent: GET
PlatyPS schema version: 2024-05-01
title: Get-ChessTournamentInformation
---

# Get-ChessTournamentInformation

## SYNOPSIS

Tournament information

## SYNTAX

### __AllParameterSets

```
Get-ChessTournamentInformation [-TournamentId] <string> [<CommonParameters>]
```

## ALIASES

This cmdlet has the following aliases,
  - None

## DESCRIPTION

The Get-ChessTournamentInformation cmdlet invokes the GET method of the /pub/tournament/{TournamentId} endpoint (Tournament information)

Get details about a daily, live, or arena tournament.

## EXAMPLES

### EXAMPLE 1

```powershell
Get-ChessTournamentInformation -TournamentId '-33rd-chesscom-quick-knockouts-1401-1600'
```

Returns the result of the /pub/tournament/{TournamentId} endpoint

### EXAMPLE 2

```powershell
'-33rd-chesscom-quick-knockouts-1401-1600' | Get-ChessTournamentInformation
```

Sends each value from the pipeline to the /pub/tournament/{TournamentId} endpoint

## PARAMETERS

### -TournamentId

The url ID of the tournament
This is the last part of the tournament url, such as -33rd-chesscom-quick-knockouts-1401-1600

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

Endpoint : GET /pub/tournament/{TournamentId}


## RELATED LINKS

- [](https://celerium.github.io/Celerium.Chess/site/Tournament/Get-ChessTournamentInformation.html)
- [](https://www.chess.com/news/view/published-data-api#pubapi-endpoint-tournament-profile)
