# Shared helpers for the Celerium.PokeAPI Pester tests
# This file is dot-sourced by each test file & is not a test file itself

function Get-TestRootPath {
    # The tests folder lives directly under the repository root
    return (Split-Path -Path $PSScriptRoot -Parent)
}

function Get-TestModulePath {
    param (
        [Parameter(Mandatory = $true)]
        [string]$ModuleName,

        [Parameter(Mandatory = $true)]
        [string]$Version,

        [Parameter(Mandatory = $true)]
        [ValidateSet('built', 'notBuilt')]
        [string]$BuildTarget
    )

    $RootPath = Get-TestRootPath

    switch ($BuildTarget) {
        'built'     { return Join-Path -Path (Join-Path -Path (Join-Path -Path $RootPath -ChildPath 'build') -ChildPath $ModuleName) -ChildPath $Version }
        'notBuilt'  { return Join-Path -Path $RootPath -ChildPath $ModuleName }
    }
}

function Import-TestModule {
    <#
        Imports the module that is being tested

        The POKEAPI_BASE_URI environment variable used to auto configure the module is removed during the
        import so that unit tests always start from a clean state, unless -KeepEnvironment is used (live tests)
    #>
    param (
        [Parameter(Mandatory = $true)]
        [string]$ModuleName,

        [Parameter(Mandatory = $true)]
        [string]$Version,

        [Parameter(Mandatory = $true)]
        [ValidateSet('built', 'notBuilt')]
        [string]$BuildTarget,

        [switch]$KeepEnvironment
    )

    $ModulePath = Get-TestModulePath -ModuleName $ModuleName -Version $Version -BuildTarget $BuildTarget
    $ModulePsd1 = Join-Path -Path $ModulePath -ChildPath "$ModuleName.psd1"

    if (Get-Module -Name $ModuleName) { Remove-Module -Name $ModuleName -Force }

    $Saved = @{}
    if (-not $KeepEnvironment) {
        foreach ($Name in @('POKEAPI_BASE_URI')) {
            $Saved[$Name] = [Environment]::GetEnvironmentVariable($Name)
            [Environment]::SetEnvironmentVariable($Name, $null)
        }
    }

    try     { Import-Module -Name $ModulePsd1 -Force -ErrorAction Stop *> $null }
    finally { foreach ($Name in $Saved.Keys) { [Environment]::SetEnvironmentVariable($Name, $Saved[$Name]) } }
}

function Import-PokeTestModule {
    # Kept for the existing test files, -RootPath is not needed as the root path is found from this file
    param (
        [Parameter(Mandatory = $true)]
        [string]$ModuleName,

        [Parameter(Mandatory = $true)]
        [string]$Version,

        [Parameter(Mandatory = $true)]
        [ValidateSet('built', 'notBuilt')]
        [string]$BuildTarget,

        [string]$RootPath
    )

    Import-TestModule -ModuleName $ModuleName -Version $Version -BuildTarget $BuildTarget
}

function Add-TestHttpFallbackMock {
    <#
        Unit tests never send a request to PokeAPI. Any HTTP request that is not mocked by a test
        hits these fallback mocks & fails the test. Mocks defined in a test or BeforeEach block win
    #>
    param (
        [Parameter(Mandatory = $true)]
        [string]$ModuleName
    )

    Mock -ModuleName $ModuleName -CommandName Invoke-WebRequest -MockWith { throw "Unmocked Invoke-WebRequest call to [ $Uri ] in a unit test" }
    Mock -ModuleName $ModuleName -CommandName Invoke-RestMethod -MockWith { throw "Unmocked Invoke-RestMethod call to [ $Uri ] in a unit test" }
}

function Remove-TestModule {
    param ([string]$ModuleName)

    foreach ($Name in 'PokeAPIModuleBaseUri', 'PokeAPIModuleUserAgent') {
        Remove-Variable -Name $Name -Scope Global -Force -ErrorAction SilentlyContinue
    }

    if (Get-Module -Name $ModuleName) { Remove-Module -Name $ModuleName -Force }
}

function New-TestWebResponse {
    # Creates an object that looks like the output of Invoke-WebRequest
    param (
        [Parameter(Mandatory = $true)]
        [string]$Content
    )

    [PSCustomObject]@{ RawContentStream = [System.IO.MemoryStream]::new([System.Text.Encoding]::UTF8.GetBytes($Content)) }
}

function Add-FakeHttpException {
    # Windows PowerShell & PowerShell Core use different exception types, this type works for both
    if (-not ('FakeHttpException' -as [type])) {
        Add-Type -TypeDefinition @'
public class FakeHttpException : System.Exception
{
    public object Response { get; set; }
    public FakeHttpException(string message) : base(message) { }
}
'@
    }
}

function Get-TestEndpointData {
    # Reads the endpoints.csv tracking file generated with the public functions
    $CsvPath = Join-Path -Path (Join-Path -Path (Get-TestRootPath) -ChildPath 'docs') -ChildPath 'endpoints.csv'
    $Rows    = @(Import-Csv -Path $CsvPath)

    [PSCustomObject]@{
        Public      = @($Rows | Where-Object { $_.Category -ne 'Internal' })
        Internal    = @($Rows | Where-Object { $_.Category -eq 'Internal' })
        Rows        = $Rows
    }
}

function Get-TestSpecPath {
    # The newest (highest version) PokeAPI-<version>.json file in the docs folder
    $Files = @(Get-ChildItem -Path (Join-Path -Path (Get-TestRootPath) -ChildPath 'docs') -Filter 'PokeAPI-*.json' -File -ErrorAction SilentlyContinue | ForEach-Object {
        $Text = $_.BaseName -replace '^PokeAPI-v?', ''
        if ($Text -match '^\d+$') { $Text += '.0' }
        $Parsed = $null
        [PSCustomObject]@{ File = $_; Version = if ([System.Version]::TryParse($Text, [ref]$Parsed)) { $Parsed } else { [System.Version]'0.0' } }
    })

    if ($Files.Count -eq 0) { return $null }

    return ($Files | Sort-Object -Property Version, @{ Expression = { $_.File.LastWriteTime } } -Descending | Select-Object -First 1).File.FullName
}

function Test-IsWindowsPlatform {
    return ($PSEdition -eq 'Desktop' -or $IsWindows)
}
