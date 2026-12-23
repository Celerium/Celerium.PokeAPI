---
document type: cmdlet
external help file: Celerium.PokeAPI-Help.xml
grand_parent: Utility
HelpUri: https://celerium.github.io/Celerium.PokeAPI/site/Utility/Get-PokeMeta.html
Locale: en-US
Module Name: Celerium.PokeAPI
parent: GET
PlatyPS schema version: 2024-05-01
title: Get-PokeMeta
---

# Get-PokeMeta

## SYNOPSIS

Gets metadata about the PokeAPI deployment

## SYNTAX

### __AllParameterSets

```
Get-PokeMeta [-NoCache] [<CommonParameters>]
```

## ALIASES

This cmdlet has the following aliases,
  - None

## DESCRIPTION

The Get-PokeMeta cmdlet gets metadata about the current deployed version
of PokeAPI, including the git commit hash, deploy date, and tag (if any).

## EXAMPLES

### EXAMPLE 1

```powershell
Get-PokeMeta
```

Gets the metadata of the deployed version of PokeAPI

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

### System.Management.Automation.PSCustomObject

Returns the [ PokeapiMetaResponse ] schema from the PokeAPI OpenAPI spec

{{ Fill in the Description }}

## NOTES

Endpoint : GET /meta


## RELATED LINKS

- [](https://celerium.github.io/Celerium.PokeAPI/site/Utility/Get-PokeMeta.html)
