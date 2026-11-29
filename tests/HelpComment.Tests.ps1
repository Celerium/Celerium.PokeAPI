<#
    .SYNOPSIS
        Pester tests for the PowerShell help comments

    .DESCRIPTION
        Every function in the module must have a synopsis, description, example, note,
        link, and a description for each of its parameters

    .PARAMETER ModuleName
        The name of the local module to import

    .PARAMETER Version
        The version of the local module to import

    .PARAMETER BuildTarget
        Which version of the module to run tests against

        Allowed values:
            'built', 'notBuilt'

    .EXAMPLE
        Invoke-Pester -Path .\tests\HelpComments.Tests.ps1 -Output Detailed

    .LINK
        https://celerium.org

    .LINK
        https://vexx32.github.io/2020/07/08/Verify-Module-Help-Pester/
#>

#Requires -Version 5.1
#Requires -Modules @{ ModuleName='Pester'; ModuleVersion='6.2.0' }

[CmdletBinding()]
param (
    [Parameter(Mandatory = $false)]
    [ValidateNotNullOrEmpty()]
    [string]$ModuleName = 'Celerium.PokeAPI',

    [Parameter(Mandatory = $false)]
    [ValidateNotNullOrEmpty()]
    [string]$Version = '3.0.0',

    [Parameter(Mandatory = $false)]
    [ValidateSet('built', 'notBuilt')]
    [string]$BuildTarget = 'notBuilt'
)

BeforeDiscovery {

    $RootPath = Split-Path -Path $PSScriptRoot -Parent

    . (Join-Path -Path $PSScriptRoot -ChildPath 'TestHelper.ps1')
    Import-PokeTestModule -ModuleName $ModuleName -Version $Version -BuildTarget $BuildTarget -RootPath $RootPath

    $ShouldProcessParameters = 'WhatIf', 'Confirm'

    $Categories = @{}
    foreach ($Row in (Get-TestEndpointData).Rows) { if ($Row.Function) { $Categories[$Row.Function] = $Row.Category } }

    $FunctionCases = foreach ($FunctionName in (Get-Module -Name $ModuleName).ExportedFunctions.Keys | Sort-Object) {

        $HelpFunction = Get-Help -Name $FunctionName -Full

        $HelpParameters = @(Get-Help -Name $FunctionName -Parameter * -ErrorAction Ignore |
            Where-Object { $_.Name -and $_.Name -notin $ShouldProcessParameters } |
                ForEach-Object { @{ Name = $_.Name; Description = $_.Description.Text } })

        $HelpExamples = @($HelpFunction.Examples.Example |
            ForEach-Object { @{ Title = ($_.Title -replace '-', '').Trim(); Code = $_.Code; Remarks = $_.Remarks.Text } })

        @{
            FunctionName    = $FunctionName
            Category        = $Categories[$FunctionName]
            Definition      = (Get-Command -Name $FunctionName -Module $ModuleName).Definition
            Help            = $HelpFunction
            Parameters      = $HelpParameters
            Examples        = $HelpExamples
        }

    }

}

AfterAll {
    Remove-Module -Name $ModuleName -Force -ErrorAction SilentlyContinue
}

Describe "Testing the [ $BuildTarget ] version of [ $ModuleName ] help" -Tag @('Help') {

    Context '[ <FunctionName> ]' -ForEach $FunctionCases {

        It 'contains a synopsis' {
            $Help.Synopsis | Should -Not -BeNullOrEmpty
        }

        It 'contains a description' {
            $Help.Description | Should -Not -BeNullOrEmpty
        }

        It 'contains at least one example with code and a description' {
            $Examples | Should -Not -BeNullOrEmpty

            foreach ($Example in $Examples) {
                $Example.Code    | Should -Not -BeNullOrEmpty -Because "[ $($Example.Title) ] should have example code"
                $Example.Remarks | Should -Not -BeNullOrEmpty -Because "[ $($Example.Title) ] should have a description"
            }
        }

        It 'contains a note' {
            $Help.alertSet.alert.text | Should -Not -BeNullOrEmpty
        }

        It 'contains a link' {
            $Help.relatedLinks.navigationLink.uri | Should -Not -BeNullOrEmpty
        }

        It 'describes every parameter' {
            foreach ($Parameter in $Parameters) {
                $Parameter.Description | Should -Not -BeNullOrEmpty -Because "[ $($Parameter.Name) ] should have a description"
            }
        }

        It 'links to the GitHub pages documentation' {
            $Category | Should -Not -BeNullOrEmpty -Because 'every function should be listed in docs/endpoints.csv'
            $Help.relatedLinks.navigationLink.uri | Should -Contain "https://celerium.github.io/Celerium.PokeAPI/site/$Category/$FunctionName.html"
        }

        It 'has the help sections in the standard order' {
            $Positions = foreach ($Section in '.SYNOPSIS', '.DESCRIPTION', '.EXAMPLE', '.NOTES', '.LINK') { $Definition.IndexOf($Section) }
            $Positions | Should -Not -Contain -1
            ($Positions -join ',') | Should -Be (($Positions | Sort-Object) -join ',')

            # Every parameter is documented between the description & the first example
            $ParameterPosition = $Definition.IndexOf('.PARAMETER')
            if ($ParameterPosition -ge 0) {
                $ParameterPosition | Should -BeGreaterThan $Positions[1]
                $Definition.LastIndexOf('.PARAMETER') | Should -BeLessThan $Positions[2]
            }
        }

        It 'link should return 200' -Tag 'Online' {
            foreach ($Uri in $Help.relatedLinks.navigationLink.uri) {
                (Invoke-WebRequest -Uri $Uri -UseBasicParsing).StatusCode | Should -Be 200
            }
        }

    }

}
