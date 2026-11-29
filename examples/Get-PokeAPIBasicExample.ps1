<#
    .SYNOPSIS
        Basic examples of the Celerium.PokeAPI module

    .DESCRIPTION
        The Get-PokeAPIBasicExample script shows how to use the most common
        commands of the Celerium.PokeAPI module. Each example is written to
        the console so the script can be read from top to bottom.

    .PARAMETER BaseURI
        Define the base URI for the PokeAPI connection using PokeAPI's URI or a custom URI.

    .EXAMPLE
        .\Get-PokeAPIBasicExample.ps1

        Runs each of the basic examples against https://pokeapi.co/api/v2

    .NOTES
        N/A

    .LINK
        https://celerium.org/

    .LINK
        https://github.com/Celerium/Celerium.PokeAPI

#>

#Requires -Version 5.1

[CmdletBinding()]
param(
    [Parameter(Mandatory = $false)]
    [ValidateNotNullOrEmpty()]
    [string]$BaseURI
)

#Use the module from this repository when it exists, otherwise install it from the PowerShell Gallery
$RepositoryModule = Join-Path -Path $PSScriptRoot -ChildPath '../Celerium.PokeAPI/Celerium.PokeAPI.psd1'

if (Test-Path -Path $RepositoryModule) {
    Import-Module -Name $RepositoryModule -Force -Verbose:$false -ErrorAction Stop
}
else {

    if (-not (Get-Module -Name Celerium.PokeAPI -ListAvailable)) {
        Install-Module -Name Celerium.PokeAPI -Scope CurrentUser -Force
    }

    Import-Module -Name Celerium.PokeAPI -Verbose:$false -ErrorAction Stop

}

#Region    [ Configuration ]

# PokeAPI does not need an API key. The base URI only needs to be set for a self-hosted PokeAPI
if ($BaseURI) { Add-PokeAPIBaseURI -BaseURI $BaseURI } else { Add-PokeAPIBaseURI }

Write-Output 'Base URI'
Get-PokeAPIBaseURI

# Optionally save the base URI so it is loaded each time the module is imported
# Export-PokeAPIModuleSettings

#EndRegion [ Configuration ]

#Region    [ Get a resource ]

Write-Output "`nGet a Pokemon by name"
$Ditto = Get-PokePokemon -Name ditto
$Ditto | Select-Object Id, Name, Height, Weight

Write-Output "`nGet a Pokemon by id"
(Get-PokePokemon -Id 25).Name

Write-Output "`nGet the English name of an item (accented characters are supported)"
((Get-PokeItem -Name poke-ball).names | Where-Object { $_.language.name -eq 'en' }).name

#EndRegion [ Get a resource ]

#Region    [ Lists & pagination ]

Write-Output "`nGet the first 5 berries"
$Berries = Get-PokeBerry -Limit 5
"$($Berries.count) berries exist, showing $(@($Berries.results).Count)"
$Berries.results.name

Write-Output "`nSkip the first 150 Pokemon and get the next 3"
(Get-PokePokemon -Offset 150 -Limit 3).results.name

Write-Output "`nGet every type by following the next page links"
$Types = Get-PokePokemonType -AllResults
"$(@($Types.results).Count) of $($Types.count) types"

#EndRegion [ Lists & pagination ]

#Region    [ Pipeline ]

Write-Output "`nUse the results of a list to get the details of each resource"
(Get-PokeGameGeneration).results | Get-PokeGameGeneration | Select-Object Id, Name, @{ Name = 'Species'; Expression = { $_.pokemon_species.Count } }

#EndRegion [ Pipeline ]

#Region    [ Related resources ]

Write-Output "`nWhere can Ditto be found"
(Get-PokePokemonEncounter -Name ditto | Select-Object -First 3).location_area.name

Write-Output "`nWhat does the Pikachu species look like"
$Species = Get-PokePokemonSpecies -Name pikachu
$Species | Select-Object Id, Name, @{ Name = 'Generation'; Expression = { $_.generation.name } }, capture_rate, is_legendary

Write-Output "`nGet the moves that cause paralysis"
(Get-PokeMoveAilment -Name paralysis).moves.Count

#EndRegion [ Related resources ]

#Region    [ Caching ]

# Responses are cached for one hour as PokeAPI asks developers to cache resources
Write-Output "`nThe second request is served from the cache"
Measure-Command { $null = Get-PokePokemon -Name mew } | Select-Object TotalMilliseconds
Measure-Command { $null = Get-PokePokemon -Name mew } | Select-Object TotalMilliseconds

# Bypass the cache for a single request or remove everything that is cached
$null = Get-PokePokemon -Name mew -NoCache
Remove-PokeAPICache -Confirm:$false

#EndRegion [ Caching ]

#Region    [ API information ]

Write-Output "`nEvery endpoint PokeAPI offers"
Get-PokeEndpoint | Select-Object -First 5

Write-Output "`nThe version of PokeAPI that is deployed"
Get-PokeMeta

Write-Output "`nConnection details"
Get-PokeAPIMetaData | Select-Object ResponseUri, StatusCode

#EndRegion [ API information ]

#Region    [ Errors ]

Write-Output "`nA resource that does not exist writes an error"
try {
    Get-PokePokemon -Name notapokemon -ErrorAction Stop -WarningAction SilentlyContinue
}
catch {
    "Caught: $($_.Exception.Message)"
}

#EndRegion [ Errors ]
