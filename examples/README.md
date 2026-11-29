# PokeAPI Examples

The examples import the module from this repository. When the repository module is not found they install `Celerium.PokeAPI` for the current user from the configured PowerShell repository. No API key is needed.

Run an example from the repository root or from inside the examples folder:

```powershell
.\examples\Get-PokeAPIBasicExample.ps1
.\Get-PokeAPIBasicExample.ps1
```

## Basic examples

[Get-PokeAPIBasicExample.ps1](Get-PokeAPIBasicExample.ps1) walks through the most common commands:

```powershell
# Get a resource
Get-PokePokemon -Name ditto
Get-PokePokemon -Id 25

# Lists & pagination
Get-PokeBerry -Limit 5
Get-PokePokemon -Offset 150 -Limit 3
Get-PokePokemonType -AllResults

# Pipeline
(Get-PokeGameGeneration).results | Get-PokeGameGeneration

# Related resources
Get-PokePokemonEncounter -Name ditto
Get-PokePokemonSpecies -Name pikachu
Get-PokeMoveAilment -Name paralysis

# Cache
Get-PokePokemon -Name mew -NoCache
Remove-PokeAPICache

# API information
Get-PokeEndpoint
Get-PokeMeta
Get-PokeAPIMetaData

# Configuration
Add-PokeAPIBaseURI -BaseURI 'https://pokeapi.co/api/v2'
Get-PokeAPIBaseURI
Export-PokeAPIModuleSettings
```

## Report scripts

Each report script writes the results to the console, a CSV, an HTML report, or both. Reports are stored in `Celerium/<ScriptName>-Report` in the home directory unless `-ReportPath` is used.

```powershell
# Details of every Pokemon in a generation
.\Get-PokeAPIOverview\Get-PokeAPIOverview.ps1 -Generation 1
.\Get-PokeAPIOverview\Get-PokeAPIOverview.ps1 -Generation 3 -Report All -ReportPath .\reports -Verbose

# A random Pokemon with its description
.\Get-PokeAPIRandomPokemon\Get-PokeAPIRandomPokemon.ps1
.\Get-PokeAPIRandomPokemon\Get-PokeAPIRandomPokemon.ps1 -Report HTML -ShowReport
```

![Overview report](../.github/images/Celerium_PokeOverviewReport.png)

![Random Pokemon report](../.github/images/Celerium_PokeRandomPokemon.png)

Every command has examples in its help, for instance `Get-Help Get-PokePokemon -Examples`.
