---
document type: cmdlet
external help file: Celerium.Chess-Help.xml
grand_parent: Tournament
HelpUri: https://celerium.github.io/Celerium.Chess/site/Tournament/Get-ChessTournamentRoundGroupInformation.html
Locale: en-US
Module Name: Celerium.Chess
parent: GET
PlatyPS schema version: 2024-05-01
title: Get-ChessTournamentRoundGroupInformation
---

# Get-ChessTournamentRoundGroupInformation

## SYNOPSIS

Tournament round group information

## SYNTAX

### __AllParameterSets

```
Get-ChessTournamentRoundGroupInformation [-TournamentId] <string> [-Round] <int> [-Group] <int>
 [<CommonParameters>]
```

## ALIASES

This cmdlet has the following aliases,
  - None

## DESCRIPTION

The Get-ChessTournamentRoundGroupInformation cmdlet invokes the GET method of the /pub/tournament/{TournamentId}/{Round}/{Group} endpoint (Tournament round group information)

Get details about a group of a tournament round, its players, and its games.

## EXAMPLES

### EXAMPLE 1

```powershell
Get-ChessTournamentRoundGroupInformation -TournamentId '-33rd-chesscom-quick-knockouts-1401-1600' -Round 1 -Group 1
```

Returns the result of the /pub/tournament/{TournamentId}/{Round}/{Group} endpoint

### EXAMPLE 2

```powershell
'-33rd-chesscom-quick-knockouts-1401-1600' | Get-ChessTournamentRoundGroupInformation -Round 1 -Group 1
```

Sends each value from the pipeline to the /pub/tournament/{TournamentId}/{Round}/{Group} endpoint

## PARAMETERS

### -Group

The group of the tournament round

```yaml
Type: System.Int32
DefaultValue: 0
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: (All)
  Position: 2
  IsRequired: true
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: true
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -Round

The round of the tournament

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

### System.Int32

{{ Fill in the Description }}

## OUTPUTS

## NOTES

Endpoint : GET /pub/tournament/{TournamentId}/{Round}/{Group}


## RELATED LINKS

- [](https://celerium.github.io/Celerium.Chess/site/Tournament/Get-ChessTournamentRoundGroupInformation.html)
- [](https://www.chess.com/news/view/published-data-api#pubapi-endpoint-tournament-round-group)
