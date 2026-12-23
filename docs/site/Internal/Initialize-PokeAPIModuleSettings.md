---
document type: cmdlet
external help file: Celerium.PokeAPI-Help.xml
grand_parent: Internal
HelpUri: https://celerium.github.io/Celerium.PokeAPI/site/Internal/Initialize-PokeAPIModuleSettings.html
Locale: en-US
Module Name: Celerium.PokeAPI
parent: PUT
PlatyPS schema version: 2024-05-01
title: Initialize-PokeAPIModuleSettings
---

# Initialize-PokeAPIModuleSettings

## SYNOPSIS

Initializes the PokeAPI module settings.

## SYNTAX

### __AllParameterSets

```
Initialize-PokeAPIModuleSettings [-WhatIf] [-Confirm] [<CommonParameters>]
```

## ALIASES

This cmdlet has the following aliases,
  - Initialize-PokeModuleSettings

## DESCRIPTION

The Initialize-PokeAPIModuleSettings cmdlet prepares the module for use.

It enables TLS 1.2 in Windows PowerShell, creates an empty in-memory response
cache, and loads either the saved PokeAPI configuration or the default
PokeAPI base URI into the current session.

The POKEAPI_BASE_URI environment variable overrides the saved or default base URI
and a descriptive User-Agent is defined for every request.

This function runs automatically when the module is imported.

## EXAMPLES

### EXAMPLE 1

```powershell
Initialize-PokeAPIModuleSettings
```

Resets the response cache and reloads the saved PokeAPI configuration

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

The Initialize-PokeModuleSettings alias is kept for older scripts.


## RELATED LINKS

- [](https://celerium.github.io/Celerium.PokeAPI/site/Internal/Initialize-PokeAPIModuleSettings.html)
