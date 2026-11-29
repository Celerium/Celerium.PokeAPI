<#
    .SYNOPSIS
        Pester tests for the PokeAPI module settings functions

    .PARAMETER ModuleName
        The name of the local module to import

    .PARAMETER Version
        The version of the local module to import

    .PARAMETER BuildTarget
        Which version of the module to run tests against

        Allowed values:
            'built', 'notBuilt'

    .EXAMPLE
        Invoke-Pester -Path .\tests\Private\moduleSettings\ModuleSettings.Tests.ps1 -Output Detailed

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

BeforeAll {

    $TestsPath = $PSScriptRoot
    while ((Split-Path -Path $TestsPath -Leaf) -ne 'tests') { $TestsPath = Split-Path -Path $TestsPath -Parent }

    . (Join-Path -Path $TestsPath -ChildPath 'TestHelper.ps1')
    Import-PokeTestModule -ModuleName $ModuleName -Version $Version -BuildTarget $BuildTarget -RootPath (Split-Path -Path $TestsPath -Parent)
    Add-TestHttpFallbackMock -ModuleName $ModuleName

}

AfterAll {
    Remove-Module -Name $ModuleName -Force -ErrorAction SilentlyContinue
}

Describe 'Testing the PokeAPI module settings functions' -Tag @('moduleSettings') {

    BeforeEach {
        Add-PokeAPIBaseURI
        $ConfPath = Join-Path -Path $TestDrive -ChildPath ([guid]::NewGuid().ToString())
    }

    Context 'Export-PokeAPIModuleSettings' {

        It 'Exports the base URI to the configuration file' {
            Add-PokeAPIBaseURI -BaseURI 'https://pokeapi.example.com/api/v2'
            Export-PokeAPIModuleSettings -PokeAPIConfigPath $ConfPath -PokeAPIConfigFile 'test.psd1'

            $Config = Import-PowerShellDataFile -Path (Join-Path -Path $ConfPath -ChildPath 'test.psd1')
            $Config.PokeAPIModuleBaseUri | Should -Be 'https://pokeapi.example.com/api/v2'
        }

        It 'Writes an error when the base URI is not set' {
            Remove-PokeAPIBaseURI -Confirm:$false

            { Export-PokeAPIModuleSettings -PokeAPIConfigPath $ConfPath -ErrorAction Stop } | Should -Throw
            Test-Path -Path $ConfPath | Should -BeFalse
        }

        It 'Does not create the configuration file with -WhatIf' {
            Export-PokeAPIModuleSettings -PokeAPIConfigPath $ConfPath -WhatIf
            Test-Path -Path $ConfPath | Should -BeFalse
        }

    }

    Context 'Get-PokeAPIModuleSettings' {

        It 'Gets the content of the configuration file' {
            Add-PokeAPIBaseURI -BaseURI 'https://pokeapi.example.com/api/v2'
            Export-PokeAPIModuleSettings -PokeAPIConfigPath $ConfPath

            (Get-PokeAPIModuleSettings -PokeAPIConfigPath $ConfPath).PokeAPIModuleBaseUri | Should -Be 'https://pokeapi.example.com/api/v2'
        }

        It 'Returns nothing when there is no configuration file' {
            Get-PokeAPIModuleSettings -PokeAPIConfigPath $ConfPath | Should -BeNullOrEmpty
        }

        It 'Opens the configuration file with -OpenConfigFile' {
            Export-PokeAPIModuleSettings -PokeAPIConfigPath $ConfPath
            Mock -ModuleName $ModuleName Invoke-Item {}

            Get-PokeAPIModuleSettings -PokeAPIConfigPath $ConfPath -OpenConfigFile

            Should -Invoke -CommandName Invoke-Item -ModuleName $ModuleName -Times 1 -Exactly
        }

    }

    Context 'Import-PokeAPIModuleSettings' {

        It 'Imports the base URI from the configuration file' {
            Add-PokeAPIBaseURI -BaseURI 'https://pokeapi.example.com/api/v2/'
            Export-PokeAPIModuleSettings -PokeAPIConfigPath $ConfPath
            Add-PokeAPIBaseURI

            Import-PokeAPIModuleSettings -PokeAPIConfigPath $ConfPath
            Get-PokeAPIBaseURI | Should -Be 'https://pokeapi.example.com/api/v2'
        }

        It 'Uses the default base URI when there is no configuration file' {
            Add-PokeAPIBaseURI -BaseURI 'https://pokeapi.example.com/api/v2'

            Import-PokeAPIModuleSettings -PokeAPIConfigPath $ConfPath
            Get-PokeAPIBaseURI | Should -Be 'https://pokeapi.co/api/v2'
        }

        It 'Uses the default base URI and warns when the configuration file has no base URI' {
            $null = New-Item -Path $ConfPath -ItemType Directory
            Set-Content -Path (Join-Path -Path $ConfPath -ChildPath 'config.psd1') -Value '@{ Other = 1 }'
            Add-PokeAPIBaseURI -BaseURI 'https://pokeapi.example.com/api/v2'

            Import-PokeAPIModuleSettings -PokeAPIConfigPath $ConfPath -WarningVariable ImportWarning -WarningAction SilentlyContinue
            $ImportWarning | Should -Not -BeNullOrEmpty
            Get-PokeAPIBaseURI | Should -Be 'https://pokeapi.co/api/v2'
        }

    }

    Context 'Initialize-PokeAPIModuleSettings' {

        It 'Clears the response cache and imports the module settings' {
            Mock -ModuleName $ModuleName Import-PokeAPIModuleSettings {}
            InModuleScope $ModuleName { $script:PokeAPIResponseCache['test'] = 'value' }

            Initialize-PokeAPIModuleSettings -Confirm:$false

            InModuleScope $ModuleName { $script:PokeAPIResponseCache.Count } | Should -Be 0
            Should -Invoke -CommandName Import-PokeAPIModuleSettings -ModuleName $ModuleName -Times 1 -Exactly
        }

    }

    Context 'Remove-PokeAPIModuleSettings' {

        BeforeEach {
            Export-PokeAPIModuleSettings -PokeAPIConfigPath $ConfPath
        }

        It 'Removes the configuration folder' {
            Remove-PokeAPIModuleSettings -PokeAPIConfigPath $ConfPath -Confirm:$false | Should -BeLike '*removed successfully*'
            Test-Path -Path $ConfPath | Should -BeFalse
        }

        It 'Keeps the base URI variable by default' {
            Remove-PokeAPIModuleSettings -PokeAPIConfigPath $ConfPath -Confirm:$false | Out-Null
            Get-PokeAPIBaseURI | Should -Be 'https://pokeapi.co/api/v2'
        }

        It 'Removes the base URI variable with -AndVariables' {
            Remove-PokeAPIModuleSettings -PokeAPIConfigPath $ConfPath -AndVariables -Confirm:$false | Out-Null
            Get-Variable -Name PokeAPIModuleBaseUri -Scope Global -ErrorAction SilentlyContinue | Should -BeNullOrEmpty
        }

        It 'Does not remove anything with -WhatIf' {
            Remove-PokeAPIModuleSettings -PokeAPIConfigPath $ConfPath -WhatIf
            Test-Path -Path $ConfPath | Should -BeTrue
        }

        It 'Warns when the configuration folder does not exist' {
            Remove-PokeAPIModuleSettings -PokeAPIConfigPath (Join-Path -Path $TestDrive -ChildPath 'missing') -WarningVariable RemoveWarning -WarningAction SilentlyContinue
            $RemoveWarning | Should -Not -BeNullOrEmpty
        }

    }

    Context 'Legacy names & environment variables' {

        It 'Imports a configuration file saved by an older version (PokeBaseURI key)' {
            New-Item -Path $ConfPath -ItemType Directory -Force > $null
            Set-Content -Path (Join-Path -Path $ConfPath -ChildPath 'legacy.psd1') -Value "@{`n    PokeBaseURI = 'https://legacy.example.com/api/v2'`n}"

            Import-PokeAPIModuleSettings -PokeConfPath $ConfPath -PokeConfFile 'legacy.psd1'
            Get-PokeAPIBaseURI | Should -Be 'https://legacy.example.com/api/v2'
        }

        It 'Keeps the older function names as aliases [ <_> ]' -ForEach @('Export-PokeModuleSettings', 'Get-PokeModuleSettings', 'Import-PokeModuleSettings', 'Initialize-PokeModuleSettings', 'Remove-PokeModuleSettings') {
            (Get-Alias -Name $_ -ErrorAction Stop).ResolvedCommandName | Should -Be ($_ -replace '-Poke', '-PokeAPI')
        }

        It 'Uses the POKEAPI_BASE_URI environment variable when the module is imported' {
            $Saved = $env:POKEAPI_BASE_URI
            try {
                $env:POKEAPI_BASE_URI = 'https://env.example.com/api/v2/'
                Import-TestModule -ModuleName $ModuleName -Version $Version -BuildTarget $BuildTarget -KeepEnvironment
                Get-PokeAPIBaseURI | Should -Be 'https://env.example.com/api/v2'
            }
            finally {
                $env:POKEAPI_BASE_URI = $Saved
                Import-TestModule -ModuleName $ModuleName -Version $Version -BuildTarget $BuildTarget
            }
        }

        It 'Sets a descriptive User-Agent when the module is imported' {
            $global:PokeAPIModuleUserAgent | Should -BeLike 'Celerium.PokeAPI/* - *PowerShell/*'
        }

        It 'Sets a User-Agent that is a valid HTTP header value (PowerShell 7 rejects invalid values)' {
            Add-Type -AssemblyName System.Net.Http
            $Request = [System.Net.Http.HttpRequestMessage]::new()
            $Request.Headers.UserAgent.TryParseAdd($global:PokeAPIModuleUserAgent) | Should -BeTrue
            $Request.Dispose()
        }

    }

}
