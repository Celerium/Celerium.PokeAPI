---
document type: cmdlet
external help file: Celerium.PokeAPI-Help.xml
grand_parent: Pokemon
HelpUri: https://celerium.github.io/Celerium.PokeAPI/site/Pokemon/Get-PokePokemonColor.html
Locale: en-US
Module Name: Celerium.PokeAPI
parent: GET
PlatyPS schema version: 2024-05-01
title: Get-PokePokemonColor
---

# Get-PokePokemonColor

## SYNOPSIS

Gets Pokemon colors from PokeAPI

## SYNTAX

### ByAll (Default)

```
Get-PokePokemonColor [-Offset <int>] [-Limit <int>] [-AllResults] [-Query <string>] [-NoCache]
 [<CommonParameters>]
```

### ById

```
Get-PokePokemonColor -Id <int> [-NoCache] [<CommonParameters>]
```

### ByName

```
Get-PokePokemonColor -Name <string> [-NoCache] [<CommonParameters>]
```

## ALIASES

This cmdlet has the following aliases,
  - None

## DESCRIPTION

The Get-PokePokemonColor cmdlet gets Pokemon colors from PokeAPI

Colors used for sorting Pokemon in a Pokedex.
The color listed in the Pokedex is usually the color most apparent or covering each Pokemon body.

## EXAMPLES

### EXAMPLE 1

```powershell
Get-PokePokemonColor
```

Gets the first 20 Pokemon colors

### EXAMPLE 2

```powershell
Get-PokePokemonColor -Offset 20 -Limit 100
```

Gets the next 100 Pokemon colors after skipping the first 20

### EXAMPLE 3

```powershell
Get-PokePokemonColor -AllResults
```

Gets all of the Pokemon colors using 100 resources per page

### EXAMPLE 4

```powershell
Get-PokePokemonColor -Id 1
```

Gets the Pokemon color with the defined id

### EXAMPLE 5

```powershell
Get-PokePokemonColor -Name black
```

Gets the Pokemon color with the defined name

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

### -Name

Defines name of the resource

```yaml
Type: System.String
DefaultValue: ''
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: ByName
  Position: Named
  IsRequired: true
  ValueFromPipeline: true
  ValueFromPipelineByPropertyName: true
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

### System.String

{{ Fill in the Description }}

## OUTPUTS

### System.Management.Automation.PSCustomObject

Getting a resource by Id or Name returns the [ PokemonColorDetail ] schema from the PokeAPI OpenAPI spec

Listing resources returns the [ PaginatedPokemonColorSummaryList ] schema from the PokeAPI OpenAPI spec

{{ Fill in the Description }}

## NOTES

Endpoint : GET /pokemon-color
Endpoint : GET /pokemon-color/{id}
Endpoint : GET /pokemon-color/{name}


## RELATED LINKS

- [](https://celerium.github.io/Celerium.PokeAPI/site/Pokemon/Get-PokePokemonColor.html)
