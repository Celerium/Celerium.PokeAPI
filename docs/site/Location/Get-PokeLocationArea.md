---
document type: cmdlet
external help file: Celerium.PokeAPI-Help.xml
grand_parent: Location
HelpUri: https://celerium.github.io/Celerium.PokeAPI/site/Location/Get-PokeLocationArea.html
Locale: en-US
Module Name: Celerium.PokeAPI
parent: GET
PlatyPS schema version: 2024-05-01
title: Get-PokeLocationArea
---

# Get-PokeLocationArea

## SYNOPSIS

Gets location areas from PokeAPI

## SYNTAX

### ByAll (Default)

```
Get-PokeLocationArea [-Offset <int>] [-Limit <int>] [-AllResults] [-Query <string>] [-NoCache]
 [<CommonParameters>]
```

### ById

```
Get-PokeLocationArea -Id <int> [-NoCache] [<CommonParameters>]
```

### ByName

```
Get-PokeLocationArea -Name <string> [-NoCache] [<CommonParameters>]
```

## ALIASES

This cmdlet has the following aliases,
  - None

## DESCRIPTION

The Get-PokeLocationArea cmdlet gets location areas from PokeAPI

Location areas are sections of areas, such as floors in a building or cave.
Each area has its own set of possible Pokemon encounters.

## EXAMPLES

### EXAMPLE 1

```powershell
Get-PokeLocationArea
```

Gets the first 20 location areas

### EXAMPLE 2

```powershell
Get-PokeLocationArea -Offset 20 -Limit 100
```

Gets the next 100 location areas after skipping the first 20

### EXAMPLE 3

```powershell
Get-PokeLocationArea -AllResults
```

Gets all of the location areas using 100 resources per page

### EXAMPLE 4

```powershell
Get-PokeLocationArea -Id 1
```

Gets the location area with the defined id

### EXAMPLE 5

```powershell
Get-PokeLocationArea -Name canalave-city-area
```

Gets the location area with the defined name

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

Getting a resource by Id or Name returns the [ LocationAreaDetail ] schema from the PokeAPI OpenAPI spec

Listing resources returns the [ PaginatedLocationAreaSummaryList ] schema from the PokeAPI OpenAPI spec

{{ Fill in the Description }}

## NOTES

Endpoint : GET /location-area
Endpoint : GET /location-area/{id}
Endpoint : GET /location-area/{name}


## RELATED LINKS

- [](https://celerium.github.io/Celerium.PokeAPI/site/Location/Get-PokeLocationArea.html)
