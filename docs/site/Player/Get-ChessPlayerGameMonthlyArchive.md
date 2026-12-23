---
document type: cmdlet
external help file: Celerium.Chess-Help.xml
grand_parent: Player
HelpUri: https://celerium.github.io/Celerium.Chess/site/Player/Get-ChessPlayerGameMonthlyArchive.html
Locale: en-US
Module Name: Celerium.Chess
parent: GET
PlatyPS schema version: 2024-05-01
title: Get-ChessPlayerGameMonthlyArchive
---

# Get-ChessPlayerGameMonthlyArchive

## SYNOPSIS

Player Game Monthly Archive

## SYNTAX

### __AllParameterSets

```
Get-ChessPlayerGameMonthlyArchive [-Username] <string> [-Year] <int> [-Month] <int>
 [<CommonParameters>]
```

## ALIASES

This cmdlet has the following aliases,
  - None

## DESCRIPTION

The Get-ChessPlayerGameMonthlyArchive cmdlet invokes the GET method of the /pub/player/{Username}/games/{Year}/{Month} endpoint (Player Game Monthly Archive)

Get the Live and Daily Chess games that a player has finished in a month.

## EXAMPLES

### EXAMPLE 1

```powershell
Get-ChessPlayerGameMonthlyArchive -Username 'erik' -Year 2014 -Month 1
```

Returns the result of the /pub/player/{Username}/games/{Year}/{Month} endpoint

### EXAMPLE 2

```powershell
'erik' | Get-ChessPlayerGameMonthlyArchive -Year 2014 -Month 1
```

Sends each value from the pipeline to the /pub/player/{Username}/games/{Year}/{Month} endpoint

## PARAMETERS

### -Month

The month of the archive
The month is sent to Chess.com with 2 digits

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

### -Year

The 4 digit year of the archive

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

Endpoint : GET /pub/player/{Username}/games/{Year}/{Month}


## RELATED LINKS

- [](https://celerium.github.io/Celerium.Chess/site/Player/Get-ChessPlayerGameMonthlyArchive.html)
- [](https://www.chess.com/news/view/published-data-api#pubapi-endpoint-games-archive)
