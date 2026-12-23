---
document type: cmdlet
external help file: Celerium.PokeAPI-Help.xml
grand_parent: Internal
HelpUri: https://celerium.github.io/Celerium.PokeAPI/site/Internal/Remove-PokeAPIBaseURI.html
Locale: en-US
Module Name: Celerium.PokeAPI
parent: DELETE
PlatyPS schema version: 2024-05-01
title: Remove-PokeAPIBaseURI
---

# Remove-PokeAPIBaseURI

## SYNOPSIS

Removes the PokeAPI base URI global variable.

## SYNTAX

### __AllParameterSets

```
Remove-PokeAPIBaseURI [-WhatIf] [-Confirm] [<CommonParameters>]
```

## ALIASES

This cmdlet has the following aliases,
  - Remove-PokeBaseURI

## DESCRIPTION

The Remove-PokeAPIBaseURI cmdlet removes the PokeAPI base URI global variable.

Requests made after the variable is removed use the default base URI
https://pokeapi.co/api/v2

## EXAMPLES

### EXAMPLE 1

```powershell
Remove-PokeAPIBaseURI
```

Removes the PokeAPI base URI global variable.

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

The Remove-PokeBaseURI alias is kept for older scripts.


## RELATED LINKS

- [](https://celerium.github.io/Celerium.PokeAPI/site/Internal/Remove-PokeAPIBaseURI.html)
