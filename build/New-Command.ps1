<#
.NOTES
    Copyright 1990-2027 Celerium

    NAME: New-Command.ps1
    Type: PowerShell

        AUTHOR:  David Schulte
        DATE:    2026-11-15
        EMAIL:   celerium@Celerium.org
        Updated: 2026-11-22

.SYNOPSIS
    Generates the public PokeAPI functions, the endpoint tracking CSV, & the manifest export lists

.DESCRIPTION
    The New-Command.ps1 script reads build\EndpointDefinitions.psd1 and generates the following:

        - One public function per endpoint definition in Celerium.PokeAPI\Public\<Category>
        - The endpoint tracking CSV in docs\endpoints.csv
        - The NestedModules, FunctionsToExport, & AliasesToExport lists in the module manifest

    PokeAPI only publishes GET endpoints that all share the same shape (list, by id, by name) so the
    functions are generated from the small definition file instead of the OpenAPI spec. The newest
    OpenAPI spec in the docs folder (docs\PokeAPI-<version>.json, see Get-PokeAPISpec.ps1) is used to
    validate the definitions (every spec path must have a definition) & to document the response schemas.

    The hand written public functions listed in $ManualFunctions are never overwritten.

    Nothing is deleted. Files in the Public folder that are no longer generated are moved
    to the archive folder (build\Archive\<date>) so nothing is lost.

    The output is identical on every run & platform (ordinal sorting, LF line endings, UTF-8 without a BOM).

.PARAMETER ModuleName
    The name of the module the files are generated for

    Default value: Celerium.PokeAPI

.PARAMETER DefinitionPath
    Path to the endpoint definition file

    Default value: build\EndpointDefinitions.psd1

.PARAMETER JsonSpec
    Path to the OpenAPI spec used to validate the definitions

    By default the newest docs\PokeAPI-<version>.json file is used

.PARAMETER GithubPageUri
    The base url of the GitHub pages documentation used in the generated help links

    Default value: https://celerium.github.io/Celerium.PokeAPI

.EXAMPLE
    .\New-Command.ps1

    Regenerates all public functions, docs\endpoints.csv, and the manifest export lists

.EXAMPLE
    .\New-Command.ps1 -WhatIf

    Shows which files would be written without writing them

.INPUTS
    N/A

.OUTPUTS
    N/A

.LINK
    https://celerium.org

#>

<############################################################################################
                                        Code
############################################################################################>
#Requires -Version 5.1

#Region     [ Parameters ]

[CmdletBinding(SupportsShouldProcess = $true)]
param (
    [Parameter(Mandatory = $false)]
    [ValidateNotNullOrEmpty()]
    [string]$ModuleName = 'Celerium.PokeAPI',

    [Parameter(Mandatory = $false)]
    [ValidateNotNullOrEmpty()]
    [string]$DefinitionPath,

    [Parameter(Mandatory = $false)]
    [ValidateNotNullOrEmpty()]
    [string]$JsonSpec,

    [Parameter(Mandatory = $false)]
    [ValidateNotNullOrEmpty()]
    [string]$GithubPageUri = 'https://celerium.github.io/Celerium.PokeAPI'
)

#EndRegion  [ Parameters ]

Write-Verbose "START - $(Get-Date -Format yyyy-MM-dd-HH:mm)"

#Region     [ Functions ]

function Get-OrdinalSortedItem {
    # Culture independent sorting so that Windows, Linux, & macOS generate identical files
    # The sorted items are returned (the input array is never sorted in place)
    param (
        [object[]]$Items,
        [scriptblock]$Key = { $_ }
    )

    if ($Items.Count -le 1) { return $Items }

    $Keys   = [string[]]@($Items | ForEach-Object { "$(& $Key)" })
    $Order  = [int[]]@(0..($Items.Count - 1))
    [System.Array]::Sort($Keys, $Order, [System.StringComparer]::Ordinal)

    return @($Order | ForEach-Object { $Items[$_] })
}

function Write-PokeFile {
    [CmdletBinding(SupportsShouldProcess = $true)]
    param (
        [string]$Path,
        [string]$Content
    )

    $Normalized = ($Content -replace "`r?`n", "`n").TrimEnd() + "`n"

    # Unchanged files are not written so their timestamps stay the same
    if ((Test-Path -Path $Path -PathType Leaf) -and [System.IO.File]::ReadAllText($Path) -ceq $Normalized) { return }

    if ($PSCmdlet.ShouldProcess($Path, 'Write file')) {
        $Directory = Split-Path -Path $Path -Parent
        if (-not (Test-Path -Path $Directory)) { New-Item -Path $Directory -ItemType Directory -Force > $null }
        [System.IO.File]::WriteAllText($Path, $Normalized, [System.Text.UTF8Encoding]::new($false))
    }
}

function Get-PokeEndpointPath {
    # The endpoint paths (relative to the base URI) a definition covers
    param ($Endpoint)

    $Suffix     = if ($Endpoint.Suffix) { "/$($Endpoint.Suffix)" } else { '' }
    $BasePath   = "/$($Endpoint.Endpoint)"

    $Paths = [ordered]@{}
    if (-not $Endpoint.NoList)  { $Paths['ByAll']   = $BasePath }
    $Paths['ById'] = "$BasePath/{id}$Suffix"
    if ($Endpoint.Named)        { $Paths['ByName']  = "$BasePath/{name}$Suffix" }

    $Paths
}

function Get-PokeSchemaName {
    # Finds the OpenAPI response schema names for an endpoint (detail & list)
    param ($Endpoint)

    $Result = @{ Detail = $null; List = $null }

    if ($script:Specification) {

        $BasePath   = "/api/v2/$($Endpoint.Endpoint)"
        $DetailPath = if ($Endpoint.Suffix) { "$BasePath/{pokemon_id}/$($Endpoint.Suffix)" } else { "$BasePath/{id}/" }
        $ListPath   = "$BasePath/"

        foreach ($Lookup in @(@('Detail', $DetailPath), @('List', $ListPath))) {
            $PathItem = $script:Specification.paths.PSObject.Properties[$Lookup[1]]
            if (-not $PathItem) { continue }
            $Schema = $PathItem.Value.get.responses.'200'.content.'application/json'.schema
            if ($Schema.'$ref') { $Result[$Lookup[0]] = ($Schema.'$ref' -split '/')[-1] }
            elseif ($Schema.type -eq 'array' -and $Schema.items.'$ref') { $Result[$Lookup[0]] = "$(($Schema.items.'$ref' -split '/')[-1])[]" }
        }

    }

    $Result
}

function Build-PokeFunctionContent {
    param ($Endpoint)

    $Function   = $Endpoint.Function
    $Schemas    = Get-PokeSchemaName -Endpoint $Endpoint
    $Paths      = Get-PokeEndpointPath -Endpoint $Endpoint
    $Named      = [bool]$Endpoint.Named
    $NoList     = [bool]$Endpoint.NoList
    $Suffix     = if ($Endpoint.Suffix) { "/$($Endpoint.Suffix)" } else { '' }
    $BasePath   = "/$($Endpoint.Endpoint)"
    $VarName    = ($Function -replace '-', '_') + '_Parameters'
    $DefaultSet = if ($NoList) { 'ById' } else { 'ByAll' }

    $ParamHelp = [System.Collections.Generic.List[string]]::new()
    $ParamHelp.Add(@'
    .PARAMETER Id
        Defines id of the resource
'@)
    if ($Named) {
        $ParamHelp.Add(@'
    .PARAMETER Name
        Defines name of the resource
'@)
    }
    if (-not $NoList) {
        $ParamHelp.Add(@'
    .PARAMETER Offset
        Defines the resource to start from when listing resources

        By default the list starts at the first resource
'@)
        $ParamHelp.Add(@'
    .PARAMETER Limit
        Defines the amount of resources to return with each page

        By default only 20 resources are returned
'@)
        $ParamHelp.Add(@'
    .PARAMETER AllResults
        Returns all resources from an endpoint by following each next page link

        If the Limit parameter is not defined then 100 resources are requested per page
'@)
        $ParamHelp.Add(@'
    .PARAMETER Query
        Defines a case-insensitive search applied to the name of the resources

        This is only available on a self-hosted PokeAPI and is not supported by pokeapi.co
'@)
    }
    $ParamHelp.Add(@'
    .PARAMETER NoCache
        Bypasses the in-memory response cache and requests the resource from PokeAPI

        By default successful responses are cached for one hour
'@)

    $ExampleHelp = [System.Collections.Generic.List[string]]::new()
    if (-not $NoList) {
        $ExampleHelp.Add("    .EXAMPLE`n        $Function`n`n        Gets the first 20 $($Endpoint.Plural)")
        $ExampleHelp.Add("    .EXAMPLE`n        $Function -Offset 20 -Limit 100`n`n        Gets the next 100 $($Endpoint.Plural) after skipping the first 20")
        $ExampleHelp.Add("    .EXAMPLE`n        $Function -AllResults`n`n        Gets all of the $($Endpoint.Plural) using 100 resources per page")
    }
    $ExampleHelp.Add("    .EXAMPLE`n        $Function -Id $($Endpoint.ExampleId)`n`n        Gets the $($Endpoint.Singular) with the defined id")
    if ($Named) {
        $ExampleHelp.Add("    .EXAMPLE`n        $Function -Name $($Endpoint.ExampleName)`n`n        Gets the $($Endpoint.Singular) with the defined name")
    }

    $Parameters = [System.Collections.Generic.List[string]]::new()
    $Parameters.Add(@'
        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Id
'@)
    if ($Named) {
        $Parameters.Add(@'
        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ByName')]
        [ValidatePattern('^[A-Za-z0-9-]+$')]
        [string]$Name
'@)
    }
    if (-not $NoList) {
        $Parameters.Add(@'
        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(0, [Int]::MaxValue)]
        [Int]$Offset
'@)
        $Parameters.Add(@'
        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Limit
'@)
        $Parameters.Add(@'
        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [Alias('AllPages')]
        [Switch]$AllResults
'@)
        $Parameters.Add(@'
        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateNotNullOrEmpty()]
        [string]$Query
'@)
    }
    $Parameters.Add(@'
        [Parameter(Mandatory = $false)]
        [Switch]$NoCache
'@)

    $SwitchLines = [System.Collections.Generic.List[string]]::new()
    if (-not $NoList) { $SwitchLines.Add("            'ByAll'  { `$ResourceUri = '$BasePath' }") }
    $SwitchLines.Add("            'ById'   { `$ResourceUri = `"$BasePath/`$Id$Suffix`" }")
    if ($Named) { $SwitchLines.Add("            'ByName' { `$ResourceUri = `"$BasePath/`$(`$Name.ToLowerInvariant())$Suffix`" }") }

    $AllResultsArgument = if ($NoList) { '' } else { ' -AllResults:$AllResults' }

    $OutputLines = [System.Collections.Generic.List[string]]::new()
    $OutputLines.Add('System.Management.Automation.PSCustomObject')
    if ($Schemas.Detail) { $OutputLines.Add("`n`n        Getting a resource by Id or Name returns the [ $($Schemas.Detail) ] schema from the PokeAPI OpenAPI spec") }
    if ($Schemas.List -and -not $NoList) { $OutputLines.Add("`n`n        Listing resources returns the [ $($Schemas.List) ] schema from the PokeAPI OpenAPI spec") }

    $NoteLines = [System.Collections.Generic.List[string]]::new()
    foreach ($Path in $Paths.Values) { $NoteLines.Add("        Endpoint : GET $Path") }
    if ($Endpoint.Notes) { $NoteLines.Add("`n        $($Endpoint.Notes)") }

    $Content = @'
function {{Function}} {
<#
    .SYNOPSIS
        Gets {{Plural}} from PokeAPI

    .DESCRIPTION
        The {{Function}} cmdlet gets {{Plural}} from PokeAPI

        {{Description}}

{{ParameterHelp}}

{{ExampleHelp}}

    .OUTPUTS
        {{Outputs}}

    .NOTES
{{Notes}}

    .LINK
        {{GithubPageUri}}/site/{{Category}}/{{Function}}.html
#>

    [CmdletBinding(DefaultParameterSetName = '{{DefaultSet}}')]
    Param (
{{Parameters}}
    )

    begin {}

    process {

        switch ($PSCmdlet.ParameterSetName) {
{{SwitchLines}}
        }

        Write-Verbose "[ {{Function}} ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        Set-Variable -Name '{{VarName}}' -Value $PSBoundParameters -Scope Global -Force -Confirm:$false -WhatIf:$false

        Invoke-PokeAPIRequest -Method GET -ResourceUri $ResourceUri -UriFilter $PSBoundParameters{{AllResultsArgument}} -NoCache:$NoCache

    }

    end {}

}
'@

    $Replacements = [ordered]@{
        '{{ParameterHelp}}'         = ($ParamHelp -join "`n`n")
        '{{ExampleHelp}}'           = ($ExampleHelp -join "`n`n")
        '{{Parameters}}'            = ($Parameters -join ",`n`n")
        '{{SwitchLines}}'           = ($SwitchLines -join "`n")
        '{{AllResultsArgument}}'    = $AllResultsArgument
        '{{Outputs}}'               = ($OutputLines -join '')
        '{{Notes}}'                 = ($NoteLines -join "`n")
        '{{GithubPageUri}}'         = $GithubPageUri.TrimEnd('/')
        '{{Function}}'              = $Function
        '{{Plural}}'                = $Endpoint.Plural
        '{{Description}}'           = $Endpoint.Description
        '{{Category}}'              = $Endpoint.Category
        '{{DefaultSet}}'            = $DefaultSet
        '{{VarName}}'               = $VarName
    }

    foreach ($Key in $Replacements.Keys) {
        $Content = $Content.Replace($Key, $Replacements[$Key])
    }

    $Content
}

#EndRegion  [ Functions ]

#Region     [ Prerequisites ]

# $PSScriptRoot is not available in parameter defaults in Windows PowerShell 5.1
if (-not $DefinitionPath) { $DefinitionPath = Join-Path -Path $PSScriptRoot -ChildPath 'EndpointDefinitions.psd1' }

$RootPath       = Split-Path -Path $PSScriptRoot -Parent
$ModulePath     = Join-Path -Path $RootPath -ChildPath $ModuleName
$PublicPath     = Join-Path -Path $ModulePath -ChildPath 'Public'
$PrivatePath    = Join-Path -Path $ModulePath -ChildPath 'Private'
$DocsPath       = Join-Path -Path $RootPath -ChildPath 'docs'
$CsvPath        = Join-Path -Path $DocsPath -ChildPath 'endpoints.csv'
$ManifestPath   = Join-Path -Path $ModulePath -ChildPath "$ModuleName.psd1"
$ArchivePath    = Join-Path -Path (Join-Path -Path (Join-Path -Path $RootPath -ChildPath 'build') -ChildPath 'Archive') -ChildPath (Get-Date -Format 'yyyyMMdd-HHmmss')
$Definitions    = Import-PowerShellDataFile -Path $DefinitionPath
$Endpoints      = @($Definitions.Endpoints)

$Duplicates = $Endpoints | Group-Object { $_.Function } | Where-Object Count -gt 1
if ($Duplicates) { throw "Duplicate function definitions found: $($Duplicates.Name -join ', ')" }

foreach ($Endpoint in $Endpoints) {
    if ($Endpoint.Category -cnotmatch '^[A-Z][A-Za-z0-9]*$') { throw "The category [ $($Endpoint.Category) ] of [ $($Endpoint.Function) ] must be PascalCase" }
    if ($Endpoint.Function -cnotmatch '^Get-Poke[A-Z][A-Za-z0-9]*$') { throw "The function [ $($Endpoint.Function) ] must be named Get-Poke<Resource>" }
}

# Hand written public functions, they are never overwritten or archived
$ManualFunctions = @(
    [PSCustomObject]@{ Category = 'Utility'; Function = 'Get-PokeEndpoint'; EndpointUri = '/'; Example = 'Get-PokeEndpoint'; Notes = 'Lists every endpoint PokeAPI offers' }
    [PSCustomObject]@{ Category = 'Utility'; Function = 'Get-PokeMeta'; EndpointUri = '/meta'; Example = 'Get-PokeMeta'; Notes = 'Metadata about the deployed version of the API' }
)

foreach ($Manual in $ManualFunctions) {
    $ManualFile = Join-Path -Path $PublicPath -ChildPath "$($Manual.Category)/$($Manual.Function).ps1"
    if (-not (Test-Path -Path $ManualFile -PathType Leaf)) { throw "The hand written function [ $ManualFile ] was not found" }
}

# The newest OpenAPI spec (see Get-PokeAPISpec.ps1) is used to validate the definitions
if (-not $JsonSpec) {
    $SpecFiles = @(Get-ChildItem -Path $DocsPath -Filter 'PokeAPI-*.json' -File -ErrorAction SilentlyContinue | ForEach-Object {
        $Text = $_.BaseName -replace '^PokeAPI-v?', ''
        if ($Text -match '^\d+$') { $Text += '.0' }
        $Parsed = $null
        [PSCustomObject]@{ File = $_; Version = if ([System.Version]::TryParse($Text, [ref]$Parsed)) { $Parsed } else { [System.Version]'0.0' } }
    })
    if ($SpecFiles.Count) { $JsonSpec = ($SpecFiles | Sort-Object -Property Version, @{ Expression = { $_.File.LastWriteTime } } -Descending | Select-Object -First 1).File.FullName }
}

$script:Specification = $null

if ($JsonSpec -and (Test-Path -Path $JsonSpec -PathType Leaf)) {

    Write-Verbose "Validating the definitions with [ $JsonSpec ]"

    $script:Specification = [System.IO.File]::ReadAllText($JsonSpec) | ConvertFrom-Json
    $SpecificationPaths = @($script:Specification.paths.PSObject.Properties.Name)

    # Spec paths covered by the hand written functions
    $ManualPaths = '/api/v2/meta/'

    $CoveredPaths = foreach ($Endpoint in $Endpoints) {
        if ($Endpoint.Suffix) { "/api/v2/$($Endpoint.Endpoint)/{pokemon_id}/$($Endpoint.Suffix)" }
        else {
            "/api/v2/$($Endpoint.Endpoint)/{id}/"
            if (-not $Endpoint.NoList) { "/api/v2/$($Endpoint.Endpoint)/" }
        }
    }

    $Undefined = $SpecificationPaths | Where-Object { $_ -notin $CoveredPaths -and $_ -notin $ManualPaths }
    if ($Undefined) { throw "The OpenAPI spec contains paths without a definition in $(Split-Path $DefinitionPath -Leaf): $($Undefined -join ', ')" }

    foreach ($Missing in ($CoveredPaths | Where-Object { $_ -notin $SpecificationPaths })) {
        Write-Warning "[ $Missing ] is defined but is not in the OpenAPI spec (it may only be in the online documentation)"
    }

}
else {
    Write-Warning "No OpenAPI spec (docs\PokeAPI-<version>.json) was found, run Get-PokeAPISpec.ps1 to download it. The definitions are not validated"
}

#EndRegion  [ Prerequisites ]

#Region     [ Public Functions ]

$GeneratedFiles = [System.Collections.Generic.List[string]]::new()

foreach ($Endpoint in $Endpoints) {
    $FunctionPath = Join-Path -Path $PublicPath -ChildPath "$($Endpoint.Category)/$($Endpoint.Function).ps1"
    Write-PokeFile -Path $FunctionPath -Content (Build-PokeFunctionContent -Endpoint $Endpoint)
    $GeneratedFiles.Add($FunctionPath)
}

foreach ($Manual in $ManualFunctions) {
    $GeneratedFiles.Add((Join-Path -Path $PublicPath -ChildPath "$($Manual.Category)/$($Manual.Function).ps1"))
}

# Nothing is deleted. Files that are no longer generated are moved to the archive folder
# because the module build adds every file in the Public folder to the built module
$KnownFiles = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
foreach ($File in $GeneratedFiles) { [void]$KnownFiles.Add([System.IO.Path]::GetFullPath($File)) }

$StaleFiles = @(Get-ChildItem -Path $PublicPath -Recurse -File -ErrorAction SilentlyContinue | Where-Object { -not $KnownFiles.Contains($_.FullName) })

foreach ($StaleFile in $StaleFiles) {

    $ArchiveFile = Join-Path -Path $ArchivePath -ChildPath $StaleFile.FullName.Substring($ModulePath.Length + 1)

    if ($PSCmdlet.ShouldProcess($StaleFile.FullName, "Move to [ $ArchiveFile ]")) {
        New-Item -Path (Split-Path -Path $ArchiveFile -Parent) -ItemType Directory -Force > $null
        Move-Item -Path $StaleFile.FullName -Destination $ArchiveFile -Force
    }

}

if ($StaleFiles.Count) { Write-Verbose "Moved [ $($StaleFiles.Count) ] files that are no longer generated to [ $ArchivePath ]" }

# Empty folders are left behind when every file of a category was archived
foreach ($Folder in @(Get-ChildItem -Path $PublicPath -Directory -ErrorAction SilentlyContinue)) {
    if (-not (Get-ChildItem -Path $Folder.FullName -Recurse -File) -and $PSCmdlet.ShouldProcess($Folder.FullName, 'Remove empty folder')) {
        Remove-Item -Path $Folder.FullName -Recurse -Force
    }
}

#EndRegion  [ Public Functions ]

#Region     [ Manifest ]

$PrivateFiles   = @(Get-OrdinalSortedItem -Items @(Get-ChildItem -Path $PrivatePath -Filter '*.ps1' -Recurse -File) -Key { $_.FullName.Substring($ModulePath.Length + 1) -replace '\\', '/' })
$PublicFiles    = @(Get-OrdinalSortedItem -Items @($GeneratedFiles) -Key { $_.Substring($ModulePath.Length + 1) -replace '\\', '/' })

$ModuleFileEntries = @(
    foreach ($File in $PrivateFiles) { $File.FullName.Substring($ModulePath.Length + 1) -replace '\\', '/' }
    foreach ($File in $PublicFiles) { $File.Substring($ModulePath.Length + 1) -replace '\\', '/' }
)

$AllFunctions   = [System.Collections.Generic.List[string]]::new()
$AllAliases     = [System.Collections.Generic.List[string]]::new()

foreach ($File in @(@($PrivateFiles.FullName) + @($PublicFiles))) {

    # Generated files may not exist yet when the script runs with -WhatIf
    if (-not (Test-Path -Path $File -PathType Leaf)) { $AllFunctions.Add([System.IO.Path]::GetFileNameWithoutExtension($File)); continue }

    $Ast = [System.Management.Automation.Language.Parser]::ParseFile($File, [ref]$null, [ref]$null)

    foreach ($Function in @($Ast.EndBlock.Statements | Where-Object { $_ -is [System.Management.Automation.Language.FunctionDefinitionAst] })) {
        $AllFunctions.Add($Function.Name)
        foreach ($Attribute in @($Function.Body.ParamBlock.Attributes | Where-Object { $_.TypeName.Name -eq 'Alias' })) {
            foreach ($Argument in $Attribute.PositionalArguments) { $AllAliases.Add($Argument.Value) }
        }
    }

}

$NestedModules      = ($ModuleFileEntries | ForEach-Object { "                    '$_'" }) -join ",`n"
$ExportedFunctions  = (@(Get-OrdinalSortedItem -Items @($AllFunctions | Select-Object -Unique)) | ForEach-Object { "        '$_'" }) -join ",`n"
$ExportedAliases    = (@(Get-OrdinalSortedItem -Items @($AllAliases | Select-Object -Unique)) | ForEach-Object { "        '$_'" }) -join ",`n"

$Manifest = [System.IO.File]::ReadAllText($ManifestPath)
$Manifest = [regex]::Replace($Manifest, '(?s)    NestedModules = .*?(?=\r?\n\r?\n    # Functions to export)', "    NestedModules = @(`n$NestedModules`n    )")
$Manifest = [regex]::Replace($Manifest, '(?s)    FunctionsToExport = .*?(?=\r?\n\r?\n    # Cmdlets to export)', "    FunctionsToExport = @(`n$ExportedFunctions`n    )")
$Manifest = [regex]::Replace($Manifest, '(?s)    AliasesToExport = .*?(?=\r?\n\r?\n    # List of all modules)', "    AliasesToExport = @(`n$ExportedAliases`n    )")
Write-PokeFile -Path $ManifestPath -Content $Manifest

#EndRegion  [ Manifest ]

#Region     [ Endpoint tracking CSV ]

$CsvRows = [System.Collections.Generic.List[object]]::new()

foreach ($File in $PrivateFiles) {

    $FunctionName = $File.BaseName
    $Method = switch -Regex ($FunctionName) {
        '^(Get|Test|Invoke|ConvertTo|Import)-'  { 'GET' }
        '^Remove-'                              { 'DELETE' }
        default                                 { 'PUT' }
    }

    $CsvRows.Add([PSCustomObject]@{ Category = 'Internal'; EndpointUri = ''; Method = $Method; Function = $FunctionName; Example = 'N/A'; Complete = 'Yes'; Notes = '' })

}

$PublicRows = foreach ($Endpoint in $Endpoints) {

    $Notes = if ($Endpoint.Notes) { $Endpoint.Notes } else { '' }
    $Paths = Get-PokeEndpointPath -Endpoint $Endpoint

    foreach ($SetName in $Paths.Keys) {
        $Example = switch ($SetName) {
            'ByAll'     { $Endpoint.Function }
            'ById'      { "$($Endpoint.Function) -Id $($Endpoint.ExampleId)" }
            'ByName'    { "$($Endpoint.Function) -Name $($Endpoint.ExampleName)" }
        }
        [PSCustomObject]@{ Category = $Endpoint.Category; EndpointUri = $Paths[$SetName]; Method = 'GET'; Function = $Endpoint.Function; Example = $Example; Complete = 'Yes'; Notes = $Notes }
    }

}

foreach ($Manual in $ManualFunctions) {
    $PublicRows = @($PublicRows) + [PSCustomObject]@{ Category = $Manual.Category; EndpointUri = $Manual.EndpointUri; Method = 'GET'; Function = $Manual.Function; Example = $Manual.Example; Complete = 'Yes'; Notes = $Manual.Notes }
}

foreach ($Row in (Get-OrdinalSortedItem -Items @($PublicRows) -Key { "$($_.Category)`t$($_.Function)`t$($_.EndpointUri)" })) { $CsvRows.Add($Row) }

# Written with LF line endings on every platform so that the file is identical on Windows, Linux, & macOS
Write-PokeFile -Path $CsvPath -Content (@($CsvRows | ConvertTo-Csv -NoTypeInformation) -join "`n")

#EndRegion  [ Endpoint tracking CSV ]

Write-Verbose "END - $(Get-Date -Format yyyy-MM-dd-HH:mm)"
