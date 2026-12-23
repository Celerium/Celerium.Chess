---
document type: cmdlet
external help file: Celerium.Chess-Help.xml
grand_parent: Country
HelpUri: https://celerium.github.io/Celerium.Chess/site/Country/Get-ChessCountryPlayers.html
Locale: en-US
Module Name: Celerium.Chess
parent: GET
PlatyPS schema version: 2024-05-01
title: Get-ChessCountryPlayers
---

# Get-ChessCountryPlayers

## SYNOPSIS

Country Players

## SYNTAX

### __AllParameterSets

```
Get-ChessCountryPlayers [-CountryCode] <string> [<CommonParameters>]
```

## ALIASES

This cmdlet has the following aliases,
  - None

## DESCRIPTION

The Get-ChessCountryPlayers cmdlet invokes the GET method of the /pub/country/{CountryCode}/players endpoint (Country Players)

Get the usernames of the players who identify themselves as being in a country.

## EXAMPLES

### EXAMPLE 1

```powershell
Get-ChessCountryPlayers -CountryCode 'DE'
```

Returns the result of the /pub/country/{CountryCode}/players endpoint

### EXAMPLE 2

```powershell
'DE' | Get-ChessCountryPlayers
```

Sends each value from the pipeline to the /pub/country/{CountryCode}/players endpoint

## PARAMETERS

### -CountryCode

The 2 letter ISO 3166 country code
The country code is sent to Chess.com in upper case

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

Endpoint : GET /pub/country/{CountryCode}/players


## RELATED LINKS

- [](https://celerium.github.io/Celerium.Chess/site/Country/Get-ChessCountryPlayers.html)
- [](https://www.chess.com/news/view/published-data-api#pubapi-endpoint-country-players)
