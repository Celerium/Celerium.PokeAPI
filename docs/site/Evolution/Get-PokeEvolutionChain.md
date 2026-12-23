---
document type: cmdlet
external help file: Celerium.PokeAPI-Help.xml
grand_parent: Evolution
HelpUri: https://celerium.github.io/Celerium.PokeAPI/site/Evolution/Get-PokeEvolutionChain.html
Locale: en-US
Module Name: Celerium.PokeAPI
parent: GET
PlatyPS schema version: 2024-05-01
title: Get-PokeEvolutionChain
---

# Get-PokeEvolutionChain

## SYNOPSIS

Gets evolution chains from PokeAPI

## SYNTAX

### ByAll (Default)

```
Get-PokeEvolutionChain [-Offset <int>] [-Limit <int>] [-AllResults] [-Query <string>] [-NoCache]
 [<CommonParameters>]
```

### ById

```
Get-PokeEvolutionChain -Id <int> [-NoCache] [<CommonParameters>]
```

## ALIASES

This cmdlet has the following aliases,
  - None

## DESCRIPTION

The Get-PokeEvolutionChain cmdlet gets evolution chains from PokeAPI

Evolution chains are essentially family trees.
They start with the lowest stage within a family and detail evolution conditions for each as well as Pokemon they can evolve into up through the hierarchy.

## EXAMPLES

### EXAMPLE 1

```powershell
Get-PokeEvolutionChain
```

Gets the first 20 evolution chains

### EXAMPLE 2

```powershell
Get-PokeEvolutionChain -Offset 20 -Limit 100
```

Gets the next 100 evolution chains after skipping the first 20

### EXAMPLE 3

```powershell
Get-PokeEvolutionChain -AllResults
```

Gets all of the evolution chains using 100 resources per page

### EXAMPLE 4

```powershell
Get-PokeEvolutionChain -Id 1
```

Gets the evolution chain with the defined id

## PARAMETERS

### -AllResults

Returns all resources from an endpoint by following each next page link

If the Limit parameter is not defined then 100 resources are requested per page

```yaml
Type: System.Management.Automation.SwitchParameter
DefaultValue: False
SupportsWildcards: false
Aliases:
- AllPages
ParameterSets:
- Name: ByAll
  Position: Named
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -Id

Defines id of the resource

```yaml
Type: System.Int32
DefaultValue: 0
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: ById
  Position: Named
  IsRequired: true
  ValueFromPipeline: true
  ValueFromPipelineByPropertyName: true
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -Limit

Defines the amount of resources to return with each page

By default only 20 resources are returned

```yaml
Type: System.Int32
DefaultValue: 0
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: ByAll
  Position: Named
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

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

### -Offset

Defines the resource to start from when listing resources

By default the list starts at the first resource

```yaml
Type: System.Int32
DefaultValue: 0
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: ByAll
  Position: Named
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -Query

Defines a case-insensitive search applied to the name of the resources

This is only available on a self-hosted PokeAPI and is not supported by pokeapi.co

```yaml
Type: System.String
DefaultValue: ''
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: ByAll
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

### System.Int32

{{ Fill in the Description }}

## OUTPUTS

### System.Management.Automation.PSCustomObject

Getting a resource by Id or Name returns the [ EvolutionChainDetail ] schema from the PokeAPI OpenAPI spec

Listing resources returns the [ PaginatedEvolutionChainSummaryList ] schema from the PokeAPI OpenAPI spec

{{ Fill in the Description }}

## NOTES

Endpoint : GET /evolution-chain
Endpoint : GET /evolution-chain/{id}


## RELATED LINKS

- [](https://celerium.github.io/Celerium.PokeAPI/site/Evolution/Get-PokeEvolutionChain.html)
