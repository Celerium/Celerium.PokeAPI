---
title: Tracking CSV
parent: Home
nav_order: 2
---

# Tracking CSV

When updating the documentation for this project, the tracking CSV plays a huge part in organizing of the markdown documents. Any new functions or endpoints should be added to the tracking CSV when publishing an updated module or documentation version

{: .warning }
I recommend downloading the CSV from the link provided rather then viewing the table below

[Tracking CSV](https://github.com/Celerium/Celerium.PokeAPI/blob/main/docs/endpoints.csv)

---

## CSV markdown table

|Category|EndpointUri|Method|Function|Example|Complete|Notes|
|--------|-----------|------|--------|-------|--------|-----|
|Internal||GET|ConvertTo-PokeAPIQueryString|N/A|Yes||
|Internal||GET|Get-PokeAPIMetaData|N/A|Yes||
|Internal||GET|Get-PokeAPIResponse|N/A|Yes||
|Internal||GET|Invoke-PokeAPIRequest|N/A|Yes||
|Internal||PUT|Add-PokeAPIBaseURI|N/A|Yes||
|Internal||GET|Get-PokeAPIBaseURI|N/A|Yes||
|Internal||DELETE|Remove-PokeAPIBaseURI|N/A|Yes||
|Internal||DELETE|Remove-PokeAPICache|N/A|Yes||
|Internal||PUT|Export-PokeAPIModuleSettings|N/A|Yes||
|Internal||GET|Get-PokeAPIModuleSettings|N/A|Yes||
|Internal||GET|Import-PokeAPIModuleSettings|N/A|Yes||
|Internal||PUT|Initialize-PokeAPIModuleSettings|N/A|Yes||
|Internal||DELETE|Remove-PokeAPIModuleSettings|N/A|Yes||
|Berry|/berry|GET|Get-PokeBerry|Get-PokeBerry|Yes||
|Berry|/berry/{id}|GET|Get-PokeBerry|Get-PokeBerry -Id 1|Yes||
|Berry|/berry/{name}|GET|Get-PokeBerry|Get-PokeBerry -Name cheri|Yes||
|Berry|/berry-firmness|GET|Get-PokeBerryFirmness|Get-PokeBerryFirmness|Yes||
|Berry|/berry-firmness/{id}|GET|Get-PokeBerryFirmness|Get-PokeBerryFirmness -Id 1|Yes||
|Berry|/berry-firmness/{name}|GET|Get-PokeBerryFirmness|Get-PokeBerryFirmness -Name very-soft|Yes||
|Berry|/berry-flavor|GET|Get-PokeBerryFlavor|Get-PokeBerryFlavor|Yes||
|Berry|/berry-flavor/{id}|GET|Get-PokeBerryFlavor|Get-PokeBerryFlavor -Id 1|Yes||
|Berry|/berry-flavor/{name}|GET|Get-PokeBerryFlavor|Get-PokeBerryFlavor -Name spicy|Yes||
|Contest|/contest-effect|GET|Get-PokeContestEffect|Get-PokeContestEffect|Yes||
|Contest|/contest-effect/{id}|GET|Get-PokeContestEffect|Get-PokeContestEffect -Id 1|Yes||
|Contest|/super-contest-effect|GET|Get-PokeContestSuperEffect|Get-PokeContestSuperEffect|Yes||
|Contest|/super-contest-effect/{id}|GET|Get-PokeContestSuperEffect|Get-PokeContestSuperEffect -Id 1|Yes||
|Contest|/contest-type|GET|Get-PokeContestType|Get-PokeContestType|Yes||
|Contest|/contest-type/{id}|GET|Get-PokeContestType|Get-PokeContestType -Id 1|Yes||
|Contest|/contest-type/{name}|GET|Get-PokeContestType|Get-PokeContestType -Name cool|Yes||
|Currency|/currency|GET|Get-PokeCurrency|Get-PokeCurrency|Yes||
|Currency|/currency/{id}|GET|Get-PokeCurrency|Get-PokeCurrency -Id 1|Yes||
|Currency|/currency/{name}|GET|Get-PokeCurrency|Get-PokeCurrency -Name poke-dollar|Yes||
|Encounter|/encounter-condition|GET|Get-PokeEncounterCondition|Get-PokeEncounterCondition|Yes||
|Encounter|/encounter-condition/{id}|GET|Get-PokeEncounterCondition|Get-PokeEncounterCondition -Id 1|Yes||
|Encounter|/encounter-condition/{name}|GET|Get-PokeEncounterCondition|Get-PokeEncounterCondition -Name swarm|Yes||
|Encounter|/encounter-condition-value|GET|Get-PokeEncounterConditionValue|Get-PokeEncounterConditionValue|Yes||
|Encounter|/encounter-condition-value/{id}|GET|Get-PokeEncounterConditionValue|Get-PokeEncounterConditionValue -Id 1|Yes||
|Encounter|/encounter-condition-value/{name}|GET|Get-PokeEncounterConditionValue|Get-PokeEncounterConditionValue -Name swarm-yes|Yes||
|Encounter|/encounter-method|GET|Get-PokeEncounterMethod|Get-PokeEncounterMethod|Yes||
|Encounter|/encounter-method/{id}|GET|Get-PokeEncounterMethod|Get-PokeEncounterMethod -Id 1|Yes||
|Encounter|/encounter-method/{name}|GET|Get-PokeEncounterMethod|Get-PokeEncounterMethod -Name walk|Yes||
|Evolution|/evolution-chain|GET|Get-PokeEvolutionChain|Get-PokeEvolutionChain|Yes||
|Evolution|/evolution-chain/{id}|GET|Get-PokeEvolutionChain|Get-PokeEvolutionChain -Id 1|Yes||
|Evolution|/evolution-trigger|GET|Get-PokeEvolutionTrigger|Get-PokeEvolutionTrigger|Yes||
|Evolution|/evolution-trigger/{id}|GET|Get-PokeEvolutionTrigger|Get-PokeEvolutionTrigger -Id 1|Yes||
|Evolution|/evolution-trigger/{name}|GET|Get-PokeEvolutionTrigger|Get-PokeEvolutionTrigger -Name level-up|Yes||
|Evolution|/evolution-variable|GET|Get-PokeEvolutionVariable|Get-PokeEvolutionVariable|Yes||
|Evolution|/evolution-variable/{id}|GET|Get-PokeEvolutionVariable|Get-PokeEvolutionVariable -Id 1|Yes||
|Evolution|/evolution-variable/{name}|GET|Get-PokeEvolutionVariable|Get-PokeEvolutionVariable -Name encryption-constant|Yes||
|Game|/generation|GET|Get-PokeGameGeneration|Get-PokeGameGeneration|Yes||
|Game|/generation/{id}|GET|Get-PokeGameGeneration|Get-PokeGameGeneration -Id 1|Yes||
|Game|/generation/{name}|GET|Get-PokeGameGeneration|Get-PokeGameGeneration -Name generation-i|Yes||
|Game|/pokedex|GET|Get-PokeGamePokedex|Get-PokeGamePokedex|Yes||
|Game|/pokedex/{id}|GET|Get-PokeGamePokedex|Get-PokeGamePokedex -Id 1|Yes||
|Game|/pokedex/{name}|GET|Get-PokeGamePokedex|Get-PokeGamePokedex -Name national|Yes||
|Game|/version|GET|Get-PokeGameVersion|Get-PokeGameVersion|Yes||
|Game|/version/{id}|GET|Get-PokeGameVersion|Get-PokeGameVersion -Id 1|Yes||
|Game|/version/{name}|GET|Get-PokeGameVersion|Get-PokeGameVersion -Name red|Yes||
|Game|/version-group|GET|Get-PokeGameVersionGroup|Get-PokeGameVersionGroup|Yes||
|Game|/version-group/{id}|GET|Get-PokeGameVersionGroup|Get-PokeGameVersionGroup -Id 1|Yes||
|Game|/version-group/{name}|GET|Get-PokeGameVersionGroup|Get-PokeGameVersionGroup -Name red-blue|Yes||
|Item|/item|GET|Get-PokeItem|Get-PokeItem|Yes||
|Item|/item/{id}|GET|Get-PokeItem|Get-PokeItem -Id 1|Yes||
|Item|/item/{name}|GET|Get-PokeItem|Get-PokeItem -Name master-ball|Yes||
|Item|/item-attribute|GET|Get-PokeItemAttribute|Get-PokeItemAttribute|Yes||
|Item|/item-attribute/{id}|GET|Get-PokeItemAttribute|Get-PokeItemAttribute -Id 1|Yes||
|Item|/item-attribute/{name}|GET|Get-PokeItemAttribute|Get-PokeItemAttribute -Name countable|Yes||
|Item|/item-category|GET|Get-PokeItemCategory|Get-PokeItemCategory|Yes||
|Item|/item-category/{id}|GET|Get-PokeItemCategory|Get-PokeItemCategory -Id 1|Yes||
|Item|/item-category/{name}|GET|Get-PokeItemCategory|Get-PokeItemCategory -Name stat-boosts|Yes||
|Item|/item-fling-effect|GET|Get-PokeItemFlingEffect|Get-PokeItemFlingEffect|Yes||
|Item|/item-fling-effect/{id}|GET|Get-PokeItemFlingEffect|Get-PokeItemFlingEffect -Id 1|Yes||
|Item|/item-fling-effect/{name}|GET|Get-PokeItemFlingEffect|Get-PokeItemFlingEffect -Name badly-poison|Yes||
|Item|/item-pocket|GET|Get-PokeItemPocket|Get-PokeItemPocket|Yes||
|Item|/item-pocket/{id}|GET|Get-PokeItemPocket|Get-PokeItemPocket -Id 1|Yes||
|Item|/item-pocket/{name}|GET|Get-PokeItemPocket|Get-PokeItemPocket -Name misc|Yes||
|Location|/location|GET|Get-PokeLocation|Get-PokeLocation|Yes||
|Location|/location/{id}|GET|Get-PokeLocation|Get-PokeLocation -Id 1|Yes||
|Location|/location/{name}|GET|Get-PokeLocation|Get-PokeLocation -Name canalave-city|Yes||
|Location|/location-area|GET|Get-PokeLocationArea|Get-PokeLocationArea|Yes||
|Location|/location-area/{id}|GET|Get-PokeLocationArea|Get-PokeLocationArea -Id 1|Yes||
|Location|/location-area/{name}|GET|Get-PokeLocationArea|Get-PokeLocationArea -Name canalave-city-area|Yes||
|Location|/pal-park-area|GET|Get-PokeLocationPalParkArea|Get-PokeLocationPalParkArea|Yes||
|Location|/pal-park-area/{id}|GET|Get-PokeLocationPalParkArea|Get-PokeLocationPalParkArea -Id 1|Yes||
|Location|/pal-park-area/{name}|GET|Get-PokeLocationPalParkArea|Get-PokeLocationPalParkArea -Name forest|Yes||
|Location|/region|GET|Get-PokeLocationRegion|Get-PokeLocationRegion|Yes||
|Location|/region/{id}|GET|Get-PokeLocationRegion|Get-PokeLocationRegion -Id 1|Yes||
|Location|/region/{name}|GET|Get-PokeLocationRegion|Get-PokeLocationRegion -Name kanto|Yes||
|Machine|/machine|GET|Get-PokeMachine|Get-PokeMachine|Yes||
|Machine|/machine/{id}|GET|Get-PokeMachine|Get-PokeMachine -Id 1|Yes||
|Move|/move|GET|Get-PokeMove|Get-PokeMove|Yes||
|Move|/move/{id}|GET|Get-PokeMove|Get-PokeMove -Id 1|Yes||
|Move|/move/{name}|GET|Get-PokeMove|Get-PokeMove -Name pound|Yes||
|Move|/move-ailment|GET|Get-PokeMoveAilment|Get-PokeMoveAilment|Yes||
|Move|/move-ailment/{id}|GET|Get-PokeMoveAilment|Get-PokeMoveAilment -Id 1|Yes||
|Move|/move-ailment/{name}|GET|Get-PokeMoveAilment|Get-PokeMoveAilment -Name paralysis|Yes||
|Move|/move-battle-style|GET|Get-PokeMoveBattleStyle|Get-PokeMoveBattleStyle|Yes||
|Move|/move-battle-style/{id}|GET|Get-PokeMoveBattleStyle|Get-PokeMoveBattleStyle -Id 1|Yes||
|Move|/move-battle-style/{name}|GET|Get-PokeMoveBattleStyle|Get-PokeMoveBattleStyle -Name attack|Yes||
|Move|/move-category|GET|Get-PokeMoveCategory|Get-PokeMoveCategory|Yes||
|Move|/move-category/{id}|GET|Get-PokeMoveCategory|Get-PokeMoveCategory -Id 1|Yes||
|Move|/move-category/{name}|GET|Get-PokeMoveCategory|Get-PokeMoveCategory -Name damage|Yes||
|Move|/move-damage-class|GET|Get-PokeMoveDamageClass|Get-PokeMoveDamageClass|Yes||
|Move|/move-damage-class/{id}|GET|Get-PokeMoveDamageClass|Get-PokeMoveDamageClass -Id 1|Yes||
|Move|/move-damage-class/{name}|GET|Get-PokeMoveDamageClass|Get-PokeMoveDamageClass -Name status|Yes||
|Move|/move-learn-method|GET|Get-PokeMoveLearnMethod|Get-PokeMoveLearnMethod|Yes||
|Move|/move-learn-method/{id}|GET|Get-PokeMoveLearnMethod|Get-PokeMoveLearnMethod -Id 1|Yes||
|Move|/move-learn-method/{name}|GET|Get-PokeMoveLearnMethod|Get-PokeMoveLearnMethod -Name level-up|Yes||
|Move|/move-target|GET|Get-PokeMoveTarget|Get-PokeMoveTarget|Yes||
|Move|/move-target/{id}|GET|Get-PokeMoveTarget|Get-PokeMoveTarget -Id 1|Yes||
|Move|/move-target/{name}|GET|Get-PokeMoveTarget|Get-PokeMoveTarget -Name specific-move|Yes||
|Pokemon|/pokemon|GET|Get-PokePokemon|Get-PokePokemon|Yes||
|Pokemon|/pokemon/{id}|GET|Get-PokePokemon|Get-PokePokemon -Id 1|Yes||
|Pokemon|/pokemon/{name}|GET|Get-PokePokemon|Get-PokePokemon -Name ditto|Yes||
|Pokemon|/ability|GET|Get-PokePokemonAbility|Get-PokePokemonAbility|Yes||
|Pokemon|/ability/{id}|GET|Get-PokePokemonAbility|Get-PokePokemonAbility -Id 1|Yes||
|Pokemon|/ability/{name}|GET|Get-PokePokemonAbility|Get-PokePokemonAbility -Name stench|Yes||
|Pokemon|/characteristic|GET|Get-PokePokemonCharacteristic|Get-PokePokemonCharacteristic|Yes||
|Pokemon|/characteristic/{id}|GET|Get-PokePokemonCharacteristic|Get-PokePokemonCharacteristic -Id 1|Yes||
|Pokemon|/pokemon-color|GET|Get-PokePokemonColor|Get-PokePokemonColor|Yes||
|Pokemon|/pokemon-color/{id}|GET|Get-PokePokemonColor|Get-PokePokemonColor -Id 1|Yes||
|Pokemon|/pokemon-color/{name}|GET|Get-PokePokemonColor|Get-PokePokemonColor -Name black|Yes||
|Pokemon|/egg-group|GET|Get-PokePokemonEggGroup|Get-PokePokemonEggGroup|Yes||
|Pokemon|/egg-group/{id}|GET|Get-PokePokemonEggGroup|Get-PokePokemonEggGroup -Id 1|Yes||
|Pokemon|/egg-group/{name}|GET|Get-PokePokemonEggGroup|Get-PokePokemonEggGroup -Name monster|Yes||
|Pokemon|/pokemon/{id}/encounters|GET|Get-PokePokemonEncounter|Get-PokePokemonEncounter -Id 25|Yes||
|Pokemon|/pokemon/{name}/encounters|GET|Get-PokePokemonEncounter|Get-PokePokemonEncounter -Name pikachu|Yes||
|Pokemon|/pokemon-form|GET|Get-PokePokemonForm|Get-PokePokemonForm|Yes||
|Pokemon|/pokemon-form/{id}|GET|Get-PokePokemonForm|Get-PokePokemonForm -Id 1|Yes||
|Pokemon|/pokemon-form/{name}|GET|Get-PokePokemonForm|Get-PokePokemonForm -Name bulbasaur|Yes||
|Pokemon|/gender|GET|Get-PokePokemonGender|Get-PokePokemonGender|Yes||
|Pokemon|/gender/{id}|GET|Get-PokePokemonGender|Get-PokePokemonGender -Id 1|Yes||
|Pokemon|/gender/{name}|GET|Get-PokePokemonGender|Get-PokePokemonGender -Name female|Yes||
|Pokemon|/growth-rate|GET|Get-PokePokemonGrowthRate|Get-PokePokemonGrowthRate|Yes||
|Pokemon|/growth-rate/{id}|GET|Get-PokePokemonGrowthRate|Get-PokePokemonGrowthRate -Id 1|Yes||
|Pokemon|/growth-rate/{name}|GET|Get-PokePokemonGrowthRate|Get-PokePokemonGrowthRate -Name slow|Yes||
|Pokemon|/pokemon-habitat|GET|Get-PokePokemonHabitat|Get-PokePokemonHabitat|Yes||
|Pokemon|/pokemon-habitat/{id}|GET|Get-PokePokemonHabitat|Get-PokePokemonHabitat -Id 1|Yes||
|Pokemon|/pokemon-habitat/{name}|GET|Get-PokePokemonHabitat|Get-PokePokemonHabitat -Name cave|Yes||
|Pokemon|/nature|GET|Get-PokePokemonNature|Get-PokePokemonNature|Yes||
|Pokemon|/nature/{id}|GET|Get-PokePokemonNature|Get-PokePokemonNature -Id 1|Yes||
|Pokemon|/nature/{name}|GET|Get-PokePokemonNature|Get-PokePokemonNature -Name hardy|Yes||
|Pokemon|/pokeathlon-stat|GET|Get-PokePokemonPokeathlonStat|Get-PokePokemonPokeathlonStat|Yes||
|Pokemon|/pokeathlon-stat/{id}|GET|Get-PokePokemonPokeathlonStat|Get-PokePokemonPokeathlonStat -Id 1|Yes||
|Pokemon|/pokeathlon-stat/{name}|GET|Get-PokePokemonPokeathlonStat|Get-PokePokemonPokeathlonStat -Name speed|Yes||
|Pokemon|/pokemon-shape|GET|Get-PokePokemonShape|Get-PokePokemonShape|Yes||
|Pokemon|/pokemon-shape/{id}|GET|Get-PokePokemonShape|Get-PokePokemonShape -Id 1|Yes||
|Pokemon|/pokemon-shape/{name}|GET|Get-PokePokemonShape|Get-PokePokemonShape -Name ball|Yes||
|Pokemon|/pokemon-species|GET|Get-PokePokemonSpecies|Get-PokePokemonSpecies|Yes||
|Pokemon|/pokemon-species/{id}|GET|Get-PokePokemonSpecies|Get-PokePokemonSpecies -Id 1|Yes||
|Pokemon|/pokemon-species/{name}|GET|Get-PokePokemonSpecies|Get-PokePokemonSpecies -Name wormadam|Yes||
|Pokemon|/stat|GET|Get-PokePokemonStat|Get-PokePokemonStat|Yes||
|Pokemon|/stat/{id}|GET|Get-PokePokemonStat|Get-PokePokemonStat -Id 1|Yes||
|Pokemon|/stat/{name}|GET|Get-PokePokemonStat|Get-PokePokemonStat -Name hp|Yes||
|Pokemon|/type|GET|Get-PokePokemonType|Get-PokePokemonType|Yes||
|Pokemon|/type/{id}|GET|Get-PokePokemonType|Get-PokePokemonType -Id 1|Yes||
|Pokemon|/type/{name}|GET|Get-PokePokemonType|Get-PokePokemonType -Name fire|Yes||
|Utility|/|GET|Get-PokeEndpoint|Get-PokeEndpoint|Yes|Lists every endpoint PokeAPI offers|
|Utility|/language|GET|Get-PokeLanguage|Get-PokeLanguage|Yes||
|Utility|/language/{id}|GET|Get-PokeLanguage|Get-PokeLanguage -Id 9|Yes||
|Utility|/language/{name}|GET|Get-PokeLanguage|Get-PokeLanguage -Name en|Yes||
|Utility|/meta|GET|Get-PokeMeta|Get-PokeMeta|Yes|Metadata about the deployed version of the API|
