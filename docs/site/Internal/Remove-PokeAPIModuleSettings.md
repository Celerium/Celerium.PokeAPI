---
document type: cmdlet
external help file: Celerium.PokeAPI-Help.xml
grand_parent: Internal
HelpUri: https://celerium.github.io/Celerium.PokeAPI/site/Internal/Remove-PokeAPIModuleSettings.html
Locale: en-US
Module Name: Celerium.PokeAPI
parent: DELETE
PlatyPS schema version: 2024-05-01
title: Remove-PokeAPIModuleSettings
---

# Remove-PokeAPIModuleSettings

## SYNOPSIS

Removes the stored PokeAPI configuration folder.

## SYNTAX

### Set (Default)

```
Remove-PokeAPIModuleSettings [-PokeAPIConfigPath <string>] [-AndVariables] [-WhatIf] [-Confirm]
 [<CommonParameters>]
```

## ALIASES

This cmdlet has the following aliases,
  - Remove-PokeModuleSettings

## DESCRIPTION

The Remove-PokeAPIModuleSettings cmdlet removes the PokeAPI folder and its files.
This cmdlet also has the option to remove the PokeAPI variables as well.

By default configuration files are stored in the following location and will be removed:
    $env:USERPROFILE\PokeAPI

## EXAMPLES

### EXAMPLE 1

```powershell
Remove-PokeAPIModuleSettings
```

Checks to see if the default configuration folder exists and removes it if it does.

The default location of the PokeAPI configuration folder is:
    $env:USERPROFILE\PokeAPI

### EXAMPLE 2

```powershell
Remove-PokeAPIModuleSettings -PokeAPIConfigPath C:\PokeAPI -AndVariables
```

Checks to see if the defined configuration folder exists and removes it if it does.
If PokeAPI variables exist then they are removed as well.

The location of the PokeAPI configuration folder in this example is:
    C:\PokeAPI

## PARAMETERS

### -AndVariables

Define if the PokeAPI variables should be removed as well.

By default the variables are not removed.

```yaml
Type: System.Management.Automation.SwitchParameter
DefaultValue: False
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: Set
  Position: Named
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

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

### -PokeAPIConfigPath

Define the location of the PokeAPI configuration folder.

By default the configuration folder is located at:
    $env:USERPROFILE\PokeAPI

```yaml
Type: System.String
DefaultValue: $(Join-Path -Path $HOME -ChildPath $(if ($IsWindows -or $PSEdition -eq 'Desktop'){'PokeAPI'}else{'.PokeAPI'}) )
SupportsWildcards: false
Aliases:
- PokeConfPath
ParameterSets:
- Name: Set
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

The Remove-PokeModuleSettings alias is kept for older scripts.


## RELATED LINKS

- [](https://celerium.github.io/Celerium.PokeAPI/site/Internal/Remove-PokeAPIModuleSettings.html)
