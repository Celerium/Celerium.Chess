---
document type: cmdlet
external help file: Celerium.Chess-Help.xml
grand_parent: DailyPuzzle
HelpUri: https://celerium.github.io/Celerium.Chess/site/DailyPuzzle/Get-ChessRandomDailyPuzzle.html
Locale: en-US
Module Name: Celerium.Chess
parent: GET
PlatyPS schema version: 2024-05-01
title: Get-ChessRandomDailyPuzzle
---

# Get-ChessRandomDailyPuzzle

## SYNOPSIS

Random Daily Puzzle

## SYNTAX

### __AllParameterSets

```
Get-ChessRandomDailyPuzzle [<CommonParameters>]
```

## ALIASES

This cmdlet has the following aliases,
  - None

## DESCRIPTION

The Get-ChessRandomDailyPuzzle cmdlet invokes the GET method of the /pub/puzzle/random endpoint (Random Daily Puzzle)

Get information about a randomly picked daily puzzle.

## EXAMPLES

### EXAMPLE 1

```powershell
Get-ChessRandomDailyPuzzle
```

Returns the result of the /pub/puzzle/random endpoint

## PARAMETERS

### CommonParameters

This cmdlet supports the common parameters: -Debug, -ErrorAction, -ErrorVariable,
-InformationAction, -InformationVariable, -OutBuffer, -OutVariable, -PipelineVariable,
-ProgressAction, -Verbose, -WarningAction, and -WarningVariable. For more information, see
[about_CommonParameters](https://go.microsoft.com/fwlink/?LinkID=113216).

## INPUTS

## OUTPUTS

## NOTES

Endpoint : GET /pub/puzzle/random


## RELATED LINKS

- [](https://celerium.github.io/Celerium.Chess/site/DailyPuzzle/Get-ChessRandomDailyPuzzle.html)
- [](https://www.chess.com/news/view/published-data-api#pubapi-random-daily-puzzle)
