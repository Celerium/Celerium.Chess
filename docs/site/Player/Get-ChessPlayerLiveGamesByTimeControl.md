---
document type: cmdlet
external help file: Celerium.Chess-Help.xml
grand_parent: Player
HelpUri: https://celerium.github.io/Celerium.Chess/site/Player/Get-ChessPlayerLiveGamesByTimeControl.html
Locale: en-US
Module Name: Celerium.Chess
parent: GET
PlatyPS schema version: 2024-05-01
title: Get-ChessPlayerLiveGamesByTimeControl
---

# Get-ChessPlayerLiveGamesByTimeControl

## SYNOPSIS

Player Live Games by Time Control

## SYNTAX

### __AllParameterSets

```
Get-ChessPlayerLiveGamesByTimeControl [-Username] <string> [-BaseTime] <int> [[-Increment] <int>]
 [<CommonParameters>]
```

## ALIASES

This cmdlet has the following aliases,
  - None

## DESCRIPTION

The Get-ChessPlayerLiveGamesByTimeControl cmdlet invokes the GET method of the /pub/player/{Username}/games/live/{BaseTime}/{Increment} endpoint (Player Live Games by Time Control)

Get the Live Chess games that a player has finished for a time control.

## EXAMPLES

### EXAMPLE 1

```powershell
Get-ChessPlayerLiveGamesByTimeControl -Username 'erik' -BaseTime 600
```

Returns the result of the /pub/player/{Username}/games/live/{BaseTime}/{Increment} endpoint

### EXAMPLE 2

```powershell
'erik' | Get-ChessPlayerLiveGamesByTimeControl -BaseTime 600
```

Sends each value from the pipeline to the /pub/player/{Username}/games/live/{BaseTime}/{Increment} endpoint

## PARAMETERS

### -BaseTime

The base time of the time control in seconds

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

### -Increment

The increment of the time control in seconds
The default value is 0

```yaml
Type: System.Int32
DefaultValue: 0
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: (All)
  Position: 2
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: true
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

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

### System.Int32

{{ Fill in the Description }}

## OUTPUTS

## NOTES

Endpoint : GET /pub/player/{Username}/games/live/{BaseTime}/{Increment}


## RELATED LINKS

- [](https://celerium.github.io/Celerium.Chess/site/Player/Get-ChessPlayerLiveGamesByTimeControl.html)
- [](https://www.chess.com/news/view/published-data-api#pubapi-endpoint-games-live)
