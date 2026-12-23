---
document type: cmdlet
external help file: Celerium.PokeAPI-Help.xml
grand_parent: Internal
HelpUri: https://celerium.github.io/Celerium.PokeAPI/site/Internal/Get-PokeAPIMetaData.html
Locale: en-US
Module Name: Celerium.PokeAPI
parent: GET
PlatyPS schema version: 2024-05-01
title: Get-PokeAPIMetaData
---

# Get-PokeAPIMetaData

## SYNOPSIS

Gets various Api metadata values

## SYNTAX

### __AllParameterSets

```
Get-PokeAPIMetaData [[-BaseURI] <string>] [<CommonParameters>]
```

## ALIASES

This cmdlet has the following aliases,
  - Get-PokeMetaData

## DESCRIPTION

The Get-PokeAPIMetaData cmdlet gets various Api metadata values from an
Invoke-WebRequest to assist in various troubleshooting scenarios such
as connectivity or status code checks.

## EXAMPLES

### EXAMPLE 1

```powershell
Get-PokeAPIMetaData
```

Gets various Api metadata values from an Invoke-WebRequest to assist
in various troubleshooting scenarios.

The default full base uri test path is:
    https://pokeapi.co/api/v2

### EXAMPLE 2

```powershell
Get-PokeAPIMetaData -BaseURI http://myapi.gateway.example.com
```

Gets various Api metadata values from an Invoke-WebRequest to assist
in various troubleshooting scenarios.

The full base uri test path in this example is:
    http://myapi.gateway.example.com/

## PARAMETERS

### -BaseURI

Define the base URI for the PokeAPI connection using PokeAPI's URI or a custom URI.

The default base URI is https://pokeapi.co/api/v2

```yaml
Type: System.String
DefaultValue: $PokeAPIModuleBaseUri
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: (All)
  Position: 0
  IsRequired: false
  ValueFromPipeline: true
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

### System.String

{{ Fill in the Description }}

## OUTPUTS

## NOTES

The Get-PokeMetaData alias is kept for older scripts.


## RELATED LINKS

- [](https://celerium.github.io/Celerium.PokeAPI/site/Internal/Get-PokeAPIMetaData.html)
