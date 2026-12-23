---
document type: cmdlet
external help file: Celerium.PokeAPI-Help.xml
grand_parent: Utility
HelpUri: https://celerium.github.io/Celerium.PokeAPI/site/Utility/Get-PokeEndpoint.html
Locale: en-US
Module Name: Celerium.PokeAPI
parent: GET
PlatyPS schema version: 2024-05-01
title: Get-PokeEndpoint
---

# Get-PokeEndpoint

## SYNOPSIS

Gets endpoints from PokeAPI

## SYNTAX

### __AllParameterSets

```
Get-PokeEndpoint [-NoCache] [<CommonParameters>]
```

## ALIASES

This cmdlet has the following aliases,
  - None

## DESCRIPTION

The Get-PokeEndpoint cmdlet gets the list of endpoints (resource lists)
that PokeAPI offers

## EXAMPLES

### EXAMPLE 1

```powershell
Get-PokeEndpoint
```

Gets the endpoints from PokeAPI

## PARAMETERS

### -NoCache

Bypasses the in-memory response cache and requests the resource from PokeAPI

By default successful responses are cached for one hour

```yaml
Type: System.Management.Automation.SwitchParameter
DefaultValue: False
SupportsWildcards: false
Aliases: []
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

Endpoint : GET /


## RELATED LINKS

- [](https://celerium.github.io/Celerium.PokeAPI/site/Utility/Get-PokeEndpoint.html)
