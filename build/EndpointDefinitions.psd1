#
# Source of truth for every PokeAPI endpoint documented at https://pokeapi.co/docs/v2
# Used by New-PublicFunctions.ps1 to generate the public functions & docs/endpoints.csv
#
#   Category    Folder (and documentation category) the function belongs to
#   Function    Public function name (GET = Get-Poke*)
#   Endpoint    Path of the endpoint after the base URI
#   Named       $true when the endpoint supports both Id and Name, $false when only Id is supported
#   NoList      $true when the endpoint has no resource list (Id or Name is required)
#   Suffix      Optional path appended after the Id or Name
#   Plural      Plural name used in the generated help
#   Singular    Singular name used in the generated help
#   Description Description of the resource
#   ExampleId   Id used in the generated examples
#   ExampleName Name used in the generated examples
#   Notes       Optional notes added to the help & endpoint tracking CSV
#
@{
    Endpoints = @(

        # Berries
        @{ Category = 'Berry'; Function = 'Get-PokeBerry'; Endpoint = 'berry'; Named = $true; Plural = 'berries'; Singular = 'berry'
            Description = 'Berries are small fruits that can provide HP and status condition restoration, stat enhancement, and even damage negation when eaten by Pokemon.'
            ExampleId = 1; ExampleName = 'cheri' }
        @{ Category = 'Berry'; Function = 'Get-PokeBerryFirmness'; Endpoint = 'berry-firmness'; Named = $true; Plural = 'berry firmnesses'; Singular = 'berry firmness'
            Description = 'Berries can be soft or hard. Firmness is used when making Pokeblocks or Poffins.'
            ExampleId = 1; ExampleName = 'very-soft' }
        @{ Category = 'Berry'; Function = 'Get-PokeBerryFlavor'; Endpoint = 'berry-flavor'; Named = $true; Plural = 'berry flavors'; Singular = 'berry flavor'
            Description = 'Flavors determine whether a Pokemon will benefit or suffer from eating a berry based on their nature.'
            ExampleId = 1; ExampleName = 'spicy' }

        # Contests
        @{ Category = 'Contest'; Function = 'Get-PokeContestType'; Endpoint = 'contest-type'; Named = $true; Plural = 'contest types'; Singular = 'contest type'
            Description = "Contest types are categories judges used to weigh a Pokemon's condition in Pokemon contests."
            ExampleId = 1; ExampleName = 'cool' }
        @{ Category = 'Contest'; Function = 'Get-PokeContestEffect'; Endpoint = 'contest-effect'; Named = $false; Plural = 'contest effects'; Singular = 'contest effect'
            Description = 'Contest effects refer to the effects of moves when used in contests.'
            ExampleId = 1 }
        @{ Category = 'Contest'; Function = 'Get-PokeContestSuperEffect'; Endpoint = 'super-contest-effect'; Named = $false; Plural = 'super contest effects'; Singular = 'super contest effect'
            Description = 'Super contest effects refer to the effects of moves when used in super contests.'
            ExampleId = 1 }

        # Currencies
        @{ Category = 'Currency'; Function = 'Get-PokeCurrency'; Endpoint = 'currency'; Named = $true; Plural = 'currencies'; Singular = 'currency'
            Description = 'Currencies are forms of money used throughout the Pokemon games to purchase items, services, and participate in various game mechanics.'
            ExampleId = 1; ExampleName = 'poke-dollar' }

        # Encounters
        @{ Category = 'Encounter'; Function = 'Get-PokeEncounterMethod'; Endpoint = 'encounter-method'; Named = $true; Plural = 'encounter methods'; Singular = 'encounter method'
            Description = 'Methods by which the player might can encounter Pokemon in the wild, e.g., walking in tall grass.'
            ExampleId = 1; ExampleName = 'walk' }
        @{ Category = 'Encounter'; Function = 'Get-PokeEncounterCondition'; Endpoint = 'encounter-condition'; Named = $true; Plural = 'encounter conditions'; Singular = 'encounter condition'
            Description = 'Conditions which affect what pokemon might appear in the wild, e.g., day or night.'
            ExampleId = 1; ExampleName = 'swarm' }
        @{ Category = 'Encounter'; Function = 'Get-PokeEncounterConditionValue'; Endpoint = 'encounter-condition-value'; Named = $true; Plural = 'encounter condition values'; Singular = 'encounter condition value'
            Description = 'Encounter condition values are the various states that an encounter condition can have, i.e., time of day can be either day or night.'
            ExampleId = 1; ExampleName = 'swarm-yes' }

        # Evolution
        @{ Category = 'Evolution'; Function = 'Get-PokeEvolutionChain'; Endpoint = 'evolution-chain'; Named = $false; Plural = 'evolution chains'; Singular = 'evolution chain'
            Description = 'Evolution chains are essentially family trees. They start with the lowest stage within a family and detail evolution conditions for each as well as Pokemon they can evolve into up through the hierarchy.'
            ExampleId = 1 }
        @{ Category = 'Evolution'; Function = 'Get-PokeEvolutionTrigger'; Endpoint = 'evolution-trigger'; Named = $true; Plural = 'evolution triggers'; Singular = 'evolution trigger'
            Description = 'Evolution triggers are the events and conditions that cause a Pokemon to evolve.'
            ExampleId = 1; ExampleName = 'level-up' }
        @{ Category = 'Evolution'; Function = 'Get-PokeEvolutionVariable'; Endpoint = 'evolution-variable'; Named = $true; Plural = 'evolution variables'; Singular = 'evolution variable'
            Description = 'Evolution variables represent parameters used in boolean expressions for form-branching evolutions. They are either values stored on the Pokemon itself or input given by the player while evolving.'
            ExampleId = 1; ExampleName = 'encryption-constant' }

        # Games
        @{ Category = 'Game'; Function = 'Get-PokeGameGeneration'; Endpoint = 'generation'; Named = $true; Plural = 'game generations'; Singular = 'game generation'
            Description = 'A generation is a grouping of the Pokemon games that separates them based on the Pokemon they include. In each generation, a new set of Pokemon, Moves, Abilities and Types that did not exist in the previous generation are released.'
            ExampleId = 1; ExampleName = 'generation-i' }
        @{ Category = 'Game'; Function = 'Get-PokeGamePokedex'; Endpoint = 'pokedex'; Named = $true; Plural = 'game pokedexes'; Singular = 'game pokedex'
            Description = 'A Pokedex is a handheld electronic encyclopedia device; one which is capable of recording and retaining information of the various Pokemon in a given region with the exception of the national dex and some smaller dexes related to portions of a region.'
            ExampleId = 1; ExampleName = 'national' }
        @{ Category = 'Game'; Function = 'Get-PokeGameVersion'; Endpoint = 'version'; Named = $true; Plural = 'game versions'; Singular = 'game version'
            Description = 'Versions of the games, e.g., Red, Blue or Yellow.'
            ExampleId = 1; ExampleName = 'red' }
        @{ Category = 'Game'; Function = 'Get-PokeGameVersionGroup'; Endpoint = 'version-group'; Named = $true; Plural = 'game version groups'; Singular = 'game version group'
            Description = 'Version groups categorize highly similar versions of the games.'
            ExampleId = 1; ExampleName = 'red-blue' }

        # Items
        @{ Category = 'Item'; Function = 'Get-PokeItem'; Endpoint = 'item'; Named = $true; Plural = 'items'; Singular = 'item'
            Description = 'An item is an object in the games which the player can pick up, keep in their bag, and use in some manner. They have various uses, including healing, powering up, helping catch Pokemon, or to access a new area.'
            ExampleId = 1; ExampleName = 'master-ball' }
        @{ Category = 'Item'; Function = 'Get-PokeItemAttribute'; Endpoint = 'item-attribute'; Named = $true; Plural = 'item attributes'; Singular = 'item attribute'
            Description = 'Item attributes define particular aspects of items, e.g. "usable in battle" or "consumed on use".'
            ExampleId = 1; ExampleName = 'countable' }
        @{ Category = 'Item'; Function = 'Get-PokeItemCategory'; Endpoint = 'item-category'; Named = $true; Plural = 'item categories'; Singular = 'item category'
            Description = 'Item categories determine where items will be placed in the players bag.'
            ExampleId = 1; ExampleName = 'stat-boosts' }
        @{ Category = 'Item'; Function = 'Get-PokeItemFlingEffect'; Endpoint = 'item-fling-effect'; Named = $true; Plural = 'item fling effects'; Singular = 'item fling effect'
            Description = 'The various effects of the move "Fling" when used with different items.'
            ExampleId = 1; ExampleName = 'badly-poison' }
        @{ Category = 'Item'; Function = 'Get-PokeItemPocket'; Endpoint = 'item-pocket'; Named = $true; Plural = 'item pockets'; Singular = 'item pocket'
            Description = "Pockets within the players bag used for storing items by category."
            ExampleId = 1; ExampleName = 'misc' }

        # Locations
        @{ Category = 'Location'; Function = 'Get-PokeLocation'; Endpoint = 'location'; Named = $true; Plural = 'locations'; Singular = 'location'
            Description = 'Locations that can be visited within the games. Locations make up sizable portions of regions, like cities or routes.'
            ExampleId = 1; ExampleName = 'canalave-city' }
        @{ Category = 'Location'; Function = 'Get-PokeLocationArea'; Endpoint = 'location-area'; Named = $true; Plural = 'location areas'; Singular = 'location area'
            Description = 'Location areas are sections of areas, such as floors in a building or cave. Each area has its own set of possible Pokemon encounters.'
            ExampleId = 1; ExampleName = 'canalave-city-area' }
        @{ Category = 'Location'; Function = 'Get-PokeLocationPalParkArea'; Endpoint = 'pal-park-area'; Named = $true; Plural = 'pal park areas'; Singular = 'pal park area'
            Description = 'Areas used for grouping Pokemon encounters in Pal Park. They are like habitats that are specific to Pal Park.'
            ExampleId = 1; ExampleName = 'forest' }
        @{ Category = 'Location'; Function = 'Get-PokeLocationRegion'; Endpoint = 'region'; Named = $true; Plural = 'regions'; Singular = 'region'
            Description = 'A region is an organized area of the Pokemon world. Most often, the main difference between regions is the species of Pokemon that can be encountered within them.'
            ExampleId = 1; ExampleName = 'kanto' }

        # Machines
        @{ Category = 'Machine'; Function = 'Get-PokeMachine'; Endpoint = 'machine'; Named = $false; Plural = 'machines'; Singular = 'machine'
            Description = 'Machines are the representation of items that teach moves to Pokemon. They vary from version to version, so it is not certain that one specific TM or HM corresponds to a single Machine.'
            ExampleId = 1 }

        # Moves
        @{ Category = 'Move'; Function = 'Get-PokeMove'; Endpoint = 'move'; Named = $true; Plural = 'moves'; Singular = 'move'
            Description = 'Moves are the skills of Pokemon in battle. In battle, a Pokemon uses one move each turn.'
            ExampleId = 1; ExampleName = 'pound' }
        @{ Category = 'Move'; Function = 'Get-PokeMoveAilment'; Endpoint = 'move-ailment'; Named = $true; Plural = 'move ailments'; Singular = 'move ailment'
            Description = 'Move Ailments are status conditions caused by moves used during battle.'
            ExampleId = 1; ExampleName = 'paralysis' }
        @{ Category = 'Move'; Function = 'Get-PokeMoveBattleStyle'; Endpoint = 'move-battle-style'; Named = $true; Plural = 'move battle styles'; Singular = 'move battle style'
            Description = 'Styles of moves when used in the Battle Palace.'
            ExampleId = 1; ExampleName = 'attack' }
        @{ Category = 'Move'; Function = 'Get-PokeMoveCategory'; Endpoint = 'move-category'; Named = $true; Plural = 'move categories'; Singular = 'move category'
            Description = 'Very general categories that loosely group move effects.'
            ExampleId = 1; ExampleName = 'damage' }
        @{ Category = 'Move'; Function = 'Get-PokeMoveDamageClass'; Endpoint = 'move-damage-class'; Named = $true; Plural = 'move damage classes'; Singular = 'move damage class'
            Description = 'Damage classes moves can have, e.g. physical, special, or non-damaging.'
            ExampleId = 1; ExampleName = 'status' }
        @{ Category = 'Move'; Function = 'Get-PokeMoveLearnMethod'; Endpoint = 'move-learn-method'; Named = $true; Plural = 'move learn methods'; Singular = 'move learn method'
            Description = 'Methods by which Pokemon can learn moves.'
            ExampleId = 1; ExampleName = 'level-up' }
        @{ Category = 'Move'; Function = 'Get-PokeMoveTarget'; Endpoint = 'move-target'; Named = $true; Plural = 'move targets'; Singular = 'move target'
            Description = 'Targets moves can be directed at during battle. Targets can be Pokemon, environments or even other moves.'
            ExampleId = 1; ExampleName = 'specific-move' }

        # Pokemon
        @{ Category = 'Pokemon'; Function = 'Get-PokePokemon'; Endpoint = 'pokemon'; Named = $true; Plural = 'Pokemon'; Singular = 'Pokemon'
            Description = 'Pokemon are the creatures that inhabit the world of the Pokemon games. They can be caught using Pokeballs and trained by battling with other Pokemon. Each Pokemon belongs to a specific species but may take on a variant which makes it differ from other Pokemon of the same species, such as base stats, available abilities and typings.'
            ExampleId = 1; ExampleName = 'ditto' }
        @{ Category = 'Pokemon'; Function = 'Get-PokePokemonAbility'; Endpoint = 'ability'; Named = $true; Plural = 'Pokemon abilities'; Singular = 'Pokemon ability'
            Description = 'Abilities provide passive effects for Pokemon in battle or in the overworld. Pokemon have multiple possible abilities but can have only one ability at a time.'
            ExampleId = 1; ExampleName = 'stench' }
        @{ Category = 'Pokemon'; Function = 'Get-PokePokemonCharacteristic'; Endpoint = 'characteristic'; Named = $false; Plural = 'Pokemon characteristics'; Singular = 'Pokemon characteristic'
            Description = 'Characteristics indicate which stat contains a Pokemon highest IV. A Pokemon has exactly one Characteristic, which depends on its IVs in a certain way.'
            ExampleId = 1 }
        @{ Category = 'Pokemon'; Function = 'Get-PokePokemonColor'; Endpoint = 'pokemon-color'; Named = $true; Plural = 'Pokemon colors'; Singular = 'Pokemon color'
            Description = 'Colors used for sorting Pokemon in a Pokedex. The color listed in the Pokedex is usually the color most apparent or covering each Pokemon body.'
            ExampleId = 1; ExampleName = 'black' }
        @{ Category = 'Pokemon'; Function = 'Get-PokePokemonEggGroup'; Endpoint = 'egg-group'; Named = $true; Plural = 'egg groups'; Singular = 'egg group'
            Description = 'Egg Groups are categories which determine which Pokemon are able to interbreed.'
            ExampleId = 1; ExampleName = 'monster' }
        @{ Category = 'Pokemon'; Function = 'Get-PokePokemonEncounter'; Endpoint = 'pokemon'; Suffix = 'encounters'; Named = $true; NoList = $true; Plural = 'Pokemon location areas'; Singular = 'Pokemon location area'
            Description = 'Pokemon Location Areas are areas where Pokemon can be found.'
            ExampleId = 25; ExampleName = 'pikachu' }
        @{ Category = 'Pokemon'; Function = 'Get-PokePokemonForm'; Endpoint = 'pokemon-form'; Named = $true; Plural = 'Pokemon forms'; Singular = 'Pokemon form'
            Description = 'Some Pokemon may appear in one of multiple, visually different forms. These differences are purely cosmetic. For variations within a Pokemon species, which do differ in more than just visuals, the Pokemon entity is used to represent such a variety.'
            ExampleId = 1; ExampleName = 'bulbasaur' }
        @{ Category = 'Pokemon'; Function = 'Get-PokePokemonGender'; Endpoint = 'gender'; Named = $true; Plural = 'genders'; Singular = 'gender'
            Description = 'Genders were introduced in Generation II for the purposes of breeding Pokemon but can also result in visual differences or differences in move sets.'
            ExampleId = 1; ExampleName = 'female' }
        @{ Category = 'Pokemon'; Function = 'Get-PokePokemonGrowthRate'; Endpoint = 'growth-rate'; Named = $true; Plural = 'growth rates'; Singular = 'growth rate'
            Description = 'Growth rates are the speed with which Pokemon gain levels through experience.'
            ExampleId = 1; ExampleName = 'slow' }
        @{ Category = 'Pokemon'; Function = 'Get-PokePokemonHabitat'; Endpoint = 'pokemon-habitat'; Named = $true; Plural = 'Pokemon habitats'; Singular = 'Pokemon habitat'
            Description = 'Habitats are generally different terrain Pokemon can be found in but can also be areas designated for rare or legendary Pokemon.'
            ExampleId = 1; ExampleName = 'cave' }
        @{ Category = 'Pokemon'; Function = 'Get-PokePokemonNature'; Endpoint = 'nature'; Named = $true; Plural = 'natures'; Singular = 'nature'
            Description = 'Natures influence how a Pokemon stats grow.'
            ExampleId = 1; ExampleName = 'hardy' }
        @{ Category = 'Pokemon'; Function = 'Get-PokePokemonPokeathlonStat'; Endpoint = 'pokeathlon-stat'; Named = $true; Plural = 'Pokeathlon stats'; Singular = 'Pokeathlon stat'
            Description = 'Pokeathlon Stats are different attributes of a Pokemon performance in Pokeathlon. In Pokeathlon, competitions happen on different courses; one for each of the different Pokeathlon stats.'
            ExampleId = 1; ExampleName = 'speed' }
        @{ Category = 'Pokemon'; Function = 'Get-PokePokemonShape'; Endpoint = 'pokemon-shape'; Named = $true; Plural = 'Pokemon shapes'; Singular = 'Pokemon shape'
            Description = 'Shapes used for sorting Pokemon in a Pokedex.'
            ExampleId = 1; ExampleName = 'ball' }
        @{ Category = 'Pokemon'; Function = 'Get-PokePokemonSpecies'; Endpoint = 'pokemon-species'; Named = $true; Plural = 'Pokemon species'; Singular = 'Pokemon species'
            Description = 'A Pokemon Species forms the basis for at least one Pokemon. Attributes of a Pokemon species are shared across all varieties of Pokemon within the species. A good example is Wormadam; Wormadam is the species which can be found in three different varieties, Wormadam-Plant, Wormadam-Sandy and Wormadam-Trash.'
            ExampleId = 1; ExampleName = 'wormadam' }
        @{ Category = 'Pokemon'; Function = 'Get-PokePokemonStat'; Endpoint = 'stat'; Named = $true; Plural = 'Pokemon stats'; Singular = 'Pokemon stat'
            Description = 'Stats determine certain aspects of battles. Each Pokemon has a value for each stat which grows as they gain levels and can be altered momentarily by effects in battles.'
            ExampleId = 1; ExampleName = 'hp' }
        @{ Category = 'Pokemon'; Function = 'Get-PokePokemonType'; Endpoint = 'type'; Named = $true; Plural = 'Pokemon types'; Singular = 'Pokemon type'
            Description = 'Types are properties for Pokemon and their moves. Each type has three properties: which types of Pokemon it is super effective against, which types of Pokemon it is not very effective against, and which types of Pokemon it is completely ineffective against.'
            ExampleId = 1; ExampleName = 'fire' }

        # Utility
        @{ Category = 'Utility'; Function = 'Get-PokeLanguage'; Endpoint = 'language'; Named = $true; Plural = 'languages'; Singular = 'language'
            Description = 'Languages for translations of API resource information.'
            ExampleId = 9; ExampleName = 'en' }
    )
}
