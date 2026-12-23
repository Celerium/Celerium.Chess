---
document type: cmdlet
external help file: Celerium.Chess-Help.xml
grand_parent: Internal
HelpUri: https://celerium.github.io/Celerium.Chess/site/Internal/Remove-ChessBaseUri.html
Locale: en-US
Module Name: Celerium.Chess
parent: DELETE
PlatyPS schema version: 2024-05-01
title: Remove-ChessBaseUri
---

# Remove-ChessBaseUri

## SYNOPSIS

Removes the Chess.com base URI global variable

## SYNTAX

### __AllParameterSets

```
Remove-ChessBaseUri [-WhatIf] [-Confirm] [<CommonParameters>]
```

## ALIASES

This cmdlet has the following aliases,
  - None

## DESCRIPTION

The Remove-ChessBaseUri cmdlet removes the Chess.com base URI from
the global variable

Requests cannot be sent until a base URI is set again with Add-ChessBaseUri

## EXAMPLES

### EXAMPLE 1

```powershell
Remove-ChessBaseUri
```

Removes the Chess.com base URI value from the global variable

## PARAMETERS

### -Confirm

Prompts you for confirmation before running the cmdlet.

```yaml
Type: System.Management.Automation.SwitchParameter
DefaultValue: ''
SupportsWildcards: false
Aliases:
- cf
ParameterSets:
- Name: (All)
  Position: Named
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -WhatIf

Runs the command in a mode that only reports what would happen without performing the actions.

```yaml
Type: System.Management.Automation.SwitchParameter
DefaultValue: ''
SupportsWildcards: false
Aliases:
- wi
ParameterSets:
- Name: (All)
  Position: Named
  IsRequired: false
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

- [](https://celerium.github.io/Celerium.Chess/site/Internal/Remove-ChessBaseUri.html)
