---
document type: cmdlet
external help file: Celerium.Chess-Help.xml
grand_parent: Internal
HelpUri: https://celerium.github.io/Celerium.Chess/site/Internal/Invoke-ChessRequest.html
Locale: en-US
Module Name: Celerium.Chess
parent: GET
PlatyPS schema version: 2024-05-01
title: Invoke-ChessRequest
---

# Invoke-ChessRequest

## SYNOPSIS

Makes an API request to Chess.com

## SYNTAX

### __AllParameterSets

```
Invoke-ChessRequest [[-Method] <string>] [-ResourceUri] <string> [[-Headers] <hashtable>]
 [[-Data] <Object>] [<CommonParameters>]
```

## ALIASES

This cmdlet has the following aliases,
  - None

## DESCRIPTION

The Invoke-ChessRequest cmdlet invokes an API request to the Chess.com published data API (PubAPI)

This is an internal function that is used by all public functions

The PubAPI is read-only and does not require authentication.
A recognizable user agent
should be used, see Add-ChessUserAgent

GET requests are retried when Chess.com answers with a rate limit (429) or a temporary
server error.
Any other request is never retried

## EXAMPLES

### EXAMPLE 1

```powershell
Invoke-ChessRequest -Method GET -ResourceUri '/pub/player/erik'
```

Invoke a rest method against the defined resource

### EXAMPLE 2

```powershell
Invoke-ChessRequest -ResourceUri '/pub/player/erik/games/2014/01/pgn'
```

Returns the PGN text of the games because the response is not JSON

## PARAMETERS

### -Data

Optional object to send as the JSON request body

A string is sent as is and must already be JSON, any other object is converted to JSON

```yaml
Type: System.Object
DefaultValue: ''
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: (All)
  Position: 3
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -Headers

Hashtable of additional request headers

The User-Agent header cannot be overwritten, use Add-ChessUserAgent instead

```yaml
Type: System.Collections.Hashtable
DefaultValue: ''
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: (All)
  Position: 2
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -Method

Defines the type of API method to use

Allowed values:
'GET', 'POST', 'PUT', 'PATCH', 'DELETE'

```yaml
Type: System.String
DefaultValue: GET
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: (All)
  Position: 0
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -ResourceUri

Defines the resource uri (url) path to use when creating the API call

The path is appended to the base URI defined by Add-ChessBaseUri

```yaml
Type: System.String
DefaultValue: ''
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: (All)
  Position: 1
  IsRequired: true
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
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

## OUTPUTS

## NOTES

N/A


## RELATED LINKS

- [](https://celerium.github.io/Celerium.Chess/site/Internal/Invoke-ChessRequest.html)
