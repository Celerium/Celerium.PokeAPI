<#
    .SYNOPSIS
        Pester tests for the PokeAPI module

    .DESCRIPTION
        Validates the module manifest, the exported commands, the naming
        conventions (PascalCase commands, parameters, & variables), the
        endpoint tracking CSV, and the OpenAPI specification coverage.

    .PARAMETER ModuleName
        The name of the local module to import

    .PARAMETER Version
        The version of the local module to import

    .PARAMETER BuildTarget
        Which version of the module to run tests against

        Allowed values:
            'built', 'notBuilt'

    .EXAMPLE
        Invoke-Pester -Path .\tests\Celerium.PokeAPI.Tests.ps1 -Output Detailed

    .LINK
        https://celerium.org
#>

#Requires -Version 5.1
#Requires -Modules @{ ModuleName='Pester'; ModuleVersion='6.2.0' }

[CmdletBinding()]
param (
    [Parameter(Mandatory = $false)]
    [ValidateNotNullOrEmpty()]
    [String]$ModuleName = 'Celerium.PokeAPI',

    [Parameter(Mandatory = $false)]
    [String]$Version = '3.0.0',

    [Parameter(Mandatory = $false)]
    [ValidateSet('built', 'notBuilt')]
    [string]$BuildTarget = 'notBuilt'
)

BeforeDiscovery {

    $RootPath = Split-Path -Path $PSScriptRoot -Parent

    # Scripts that must follow the PascalCase variable convention (the compiled module in the build folder is not checked)
    $ScriptCases = foreach ($Folder in $ModuleName, 'build', 'tests', 'examples') {
        Get-ChildItem -Path (Join-Path -Path $RootPath -ChildPath $Folder) -File -Recurse:($Folder -ne 'build') |
            Where-Object { $_.Extension -in '.ps1', '.psm1' } |
            ForEach-Object { @{ Name = $_.FullName.Substring($RootPath.Length + 1); Path = $_.FullName } }
    }

}

BeforeAll {

    $RootPath = Split-Path -Path $PSScriptRoot -Parent

    . (Join-Path -Path $PSScriptRoot -ChildPath 'TestHelper.ps1')
    Import-PokeTestModule -ModuleName $ModuleName -Version $Version -BuildTarget $BuildTarget -RootPath $RootPath
    Add-TestHttpFallbackMock -ModuleName $ModuleName

    $Module         = Get-Module -Name $ModuleName
    $SourcePath     = Join-Path -Path $RootPath -ChildPath $ModuleName
    $SourceNames    = @(Get-ChildItem -Path (Join-Path -Path $SourcePath -ChildPath 'Private'), (Join-Path -Path $SourcePath -ChildPath 'Public') -Filter '*.ps1' -Recurse | Select-Object -ExpandProperty BaseName)
    $PublicNames    = @(Get-ChildItem -Path (Join-Path -Path $SourcePath -ChildPath 'Public') -Filter '*.ps1' -Recurse | Select-Object -ExpandProperty BaseName)
    $Csv            = @(Import-Csv -Path (Join-Path -Path $RootPath -ChildPath 'docs/endpoints.csv'))

}

AfterAll {
    Remove-Module -Name $ModuleName -Force -ErrorAction SilentlyContinue
}

Describe "Testing the [ $BuildTarget ] version of [ $ModuleName ]" {

    Context 'Module manifest' {

        It 'Has a valid manifest' {
            { Test-ModuleManifest -Path $Module.Path.Replace('.psm1', '.psd1') -ErrorAction Stop } | Should -Not -Throw
        }

        It 'Requires PowerShell 5.1 and supports both editions' {
            $Manifest = Import-PowerShellDataFile -Path (Join-Path -Path $SourcePath -ChildPath "$ModuleName.psd1")
            $Manifest.PowerShellVersion       | Should -Be '5.1'
            $Manifest.CompatiblePSEditions    | Should -Contain 'Desktop'
            $Manifest.CompatiblePSEditions    | Should -Contain 'Core'
        }

        It 'Has the expected version when built' -Skip:($BuildTarget -ne 'built') {
            $Module.Version.ToString() | Should -Be $Version
        }

        It 'Does not use wildcards to export commands' {
            $Manifest = Import-PowerShellDataFile -Path (Join-Path -Path $SourcePath -ChildPath "$ModuleName.psd1")
            $Manifest.FunctionsToExport | Should -Not -Contain '*'
            $Manifest.AliasesToExport   | Should -Not -Contain '*'
            $Manifest.VariablesToExport | Should -BeNullOrEmpty
        }

    }

    Context 'Exported commands' {

        It 'Exports every public & private function' {
            $Exported = @($Module.ExportedFunctions.Keys)
            $Exported | Should -HaveCount $SourceNames.Count
            $SourceNames | Where-Object { $_ -notin $Exported } | Should -BeNullOrEmpty
        }

        It 'Lists every function in the source manifest' {
            $Manifest = Import-PowerShellDataFile -Path (Join-Path -Path $SourcePath -ChildPath "$ModuleName.psd1")
            @($Manifest.FunctionsToExport | Sort-Object) | Should -Be @($SourceNames | Sort-Object)
        }

        It 'Exports the Set-PokeBaseURI alias' {
            $Module.ExportedAliases.Keys | Should -Contain 'Set-PokeBaseURI'
        }

        It 'Uses an approved verb and the Poke noun prefix for every command' {
            $Verbs = (Get-Verb).Verb
            foreach ($Command in $Module.ExportedFunctions.Keys) {
                $Command | Should -Match '^[A-Z][a-z]+-Poke[A-Za-z0-9]*$'
                $Command.Split('-')[0] | Should -BeIn $Verbs
            }
        }

        It 'Uses PascalCase for every parameter' {
            $CommonParameters = [System.Management.Automation.PSCmdlet]::CommonParameters + [System.Management.Automation.PSCmdlet]::OptionalCommonParameters
            $Invalid = foreach ($Command in $Module.ExportedFunctions.Values) {
                foreach ($Parameter in ($Command.Parameters.Keys | Where-Object { $_ -notin $CommonParameters })) {
                    if ($Parameter -cnotmatch '^[A-Z][A-Za-z0-9]*$') { "$($Command.Name) -$Parameter" }
                }
            }
            $Invalid | Should -BeNullOrEmpty
        }

        It 'Maps public commands to the HTTP method they use' {
            # PokeAPI only supports GET so the only public commands are Get-Poke*
            $PublicNames | Where-Object { $_ -notlike 'Get-Poke*' } | Should -BeNullOrEmpty
        }

    }

    Context 'Variables' {

        It 'Uses PascalCase for every variable in [ <Name> ]' -ForEach $ScriptCases {

            $Tokens = $Errors = $null
            $Ast = [System.Management.Automation.Language.Parser]::ParseFile($Path, [ref]$Tokens, [ref]$Errors)
            $Errors | Should -BeNullOrEmpty

            $Automatic = 'args', 'error', 'foreach', 'input', 'matches', 'null', 'switch', 'this', 'true', 'false', '_'

            $Invalid = $Ast.FindAll({ $args[0] -is [System.Management.Automation.Language.VariableExpressionAst] }, $true) | ForEach-Object {
                $VariableName = $_.VariablePath.UserPath -replace '^(script|global|local|private|using):', ''
                if ($VariableName -cmatch '^[a-z]' -and $VariableName -notin $Automatic -and -not $_.VariablePath.IsDriveQualified) { $VariableName }
            }

            $Invalid | Select-Object -Unique | Should -BeNullOrEmpty

        }

    }

    Context 'Endpoint tracking CSV' {

        It 'Lists every function exactly with a complete status' {
            $CsvFunctions = @($Csv | Select-Object -ExpandProperty Function -Unique)
            @($CsvFunctions | Sort-Object) | Should -Be @($SourceNames | Sort-Object)
            $Csv | Where-Object { $_.Complete -ne 'Yes' } | Should -BeNullOrEmpty
        }

        It 'Only has Get public functions' {
            $Csv | Where-Object { $_.Category -ne 'Internal' -and $_.Method -ne 'GET' } | Should -BeNullOrEmpty
        }

    }

    Context 'OpenAPI specification' {

        BeforeAll {
            $Specification = [System.IO.File]::ReadAllText((Get-TestSpecPath)) | ConvertFrom-Json
        }

        It 'Is a PokeAPI OpenAPI 3 document' {
            $Specification.openapi | Should -BeLike '3.*'
            $Specification.info.title | Should -BeLike 'Pok*API'
        }

        It 'Has a command for every GET path' {
            $Endpoints = @($Csv | Where-Object { $_.Category -ne 'Internal' } | Select-Object -ExpandProperty EndpointUri)

            $Missing = foreach ($SpecificationPath in $Specification.paths.PSObject.Properties.Name) {
                $Endpoint = ($SpecificationPath -replace '^/api/v2', '' -replace '\{pokemon_id\}', '{id}').TrimEnd('/')
                if ($Endpoint -eq '') { $Endpoint = '/' }
                if ($Endpoint -notin $Endpoints) { $SpecificationPath }
            }

            $Missing | Should -BeNullOrEmpty
        }

    }

    Context 'Celerium standard manifest data' {

        BeforeAll {
            $Manifest = Import-PowerShellDataFile -Path (Join-Path -Path $SourcePath -ChildPath "$ModuleName.psd1")
        }

        It 'Manifest [ GUID ] starts with c12 (Celerium standard)' {
            $Manifest.GUID | Should -Match '^c12'
        }

        It 'Manifest [ NestedModules ] lists every source file that exists' {
            $Manifest.NestedModules | Should -HaveCount $SourceNames.Count
            foreach ($File in $Manifest.NestedModules) { Join-Path -Path $SourcePath -ChildPath $File | Should -Exist }
        }

        It 'Manifest [ AliasesToExport ] only lists aliases that resolve to an exported function' {
            foreach ($Alias in $Manifest.AliasesToExport) {
                $Module.ExportedAliases.Keys | Should -Contain $Alias
                $Module.ExportedAliases[$Alias].ResolvedCommandName | Should -BeIn @($Module.ExportedFunctions.Keys)
            }
        }

        It 'Keeps the names of older functions as aliases' {
            foreach ($Alias in 'Add-PokeBaseURI', 'Get-PokeBaseURI', 'Remove-PokeBaseURI', 'Invoke-PokeRequest', 'Remove-PokeCache', 'Import-PokeModuleSettings', 'Export-PokeModuleSettings') {
                $Module.ExportedAliases.Keys | Should -Contain $Alias
            }
        }

        It 'Manifest [ LicenseUri, ProjectUri, IconUri ] point to the Celerium.PokeAPI repository' {
            $Manifest.PrivateData.PSData.LicenseUri | Should -Be 'https://github.com/Celerium/Celerium.PokeAPI/blob/main/LICENSE'
            $Manifest.PrivateData.PSData.ProjectUri | Should -Be 'https://github.com/Celerium/Celerium.PokeAPI'
            $Manifest.PrivateData.PSData.IconUri    | Should -BeLike 'https://raw.githubusercontent.com/Celerium/Celerium.PokeAPI/*'
            Join-Path -Path $RootPath -ChildPath ($Manifest.PrivateData.PSData.IconUri -replace '^.*?/heads/main/', '') | Should -Exist
        }

        It 'Module contains only PowerShell files & the OpenAPI spec' {
            $Files = @(Get-ChildItem -Path (Split-Path -Path $Module.Path -Parent) -Recurse -File)
            $Files | Where-Object { $_.Extension -notin '.ps1', '.psm1', '.psd1', '.json' } | Should -BeNullOrEmpty
        }

        It 'Built module contains the manifest, a single psm1, & the newest OpenAPI spec' -Skip:($BuildTarget -ne 'built') {
            $BuiltPath = Split-Path -Path $Module.Path -Parent
            Join-Path -Path $BuiltPath -ChildPath "$ModuleName.psd1" | Should -Exist
            Join-Path -Path $BuiltPath -ChildPath "$ModuleName.psm1" | Should -Exist
            Join-Path -Path $BuiltPath -ChildPath (Split-Path -Path (Get-TestSpecPath) -Leaf) | Should -Exist
            @(Get-ChildItem -Path $BuiltPath -Filter '*.ps1' -Recurse) | Should -BeNullOrEmpty
        }

        It 'Uses PascalCase folder names' {
            $Folders = @(Get-ChildItem -Path (Join-Path -Path $SourcePath -ChildPath 'Private'), (Join-Path -Path $SourcePath -ChildPath 'Public') -Directory -Recurse)
            $Folders | Where-Object { $_.Name -cnotmatch '^[A-Z][A-Za-z0-9]*$' } | Should -BeNullOrEmpty
        }

    }

}
