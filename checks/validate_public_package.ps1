param(
    [string]$PackageRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
)

$ErrorActionPreference = 'Stop'

function Join-Chars {
    param([int[]]$Codes)
    return -join ($Codes | ForEach-Object { [char]$_ })
}

$forbiddenTerms = @(
    (Join-Chars @(67,58)),
    (Join-Chars @(74,101,114,115,111,110)),
    (Join-Chars @(83,85,78,65,83,83)),
    (Join-Chars @(85,115,101,114,115)),
    ((Join-Chars @(46)) + (Join-Chars @(99,111,100,101,120))),
    (Join-Chars @(67,111,100,101,120)),
    (Join-Chars @(79,112,101,110,65,73)),
    (Join-Chars @(67,104,97,116,71,80,84)),
    (Join-Chars @(71,80,84)),
    (Join-Chars @(67,108,97,117,100,101)),
    (Join-Chars @(99,108,97,117,100,101)),
    (Join-Chars @(97,115,115,105,115,116,97,110,116)),
    (Join-Chars @(97,115,105,115,116,101,110,116,101)),
    ((Join-Chars @(65)) + (Join-Chars @(73)))
)

$files = Get-ChildItem -LiteralPath $PackageRoot -Recurse -File
$failures = New-Object System.Collections.Generic.List[string]
$asciiRequiredExtensions = @('.do', '.ps1', '.tsv')

foreach ($file in $files) {
    $relative = $file.FullName.Substring($PackageRoot.Length + 1).Replace([char]92, '/')
    $text = [System.IO.File]::ReadAllText($file.FullName)

    $extension = $file.Extension.ToLowerInvariant()
    if ($asciiRequiredExtensions -contains $extension) {
        if ([Text.RegularExpressions.Regex]::IsMatch($text, '[^\x00-\x7F]')) {
            $failures.Add("no-ascii-en-archivo-tecnico: $relative")
        }
    }

    foreach ($term in $forbiddenTerms) {
        if ($text.Contains($term)) {
            $failures.Add("token-prohibido: $relative")
            break
        }
    }
}

$doFiles = Get-ChildItem -LiteralPath (Join-Path $PackageRoot 'stata') -Recurse -File -Filter '*.do'
foreach ($file in $doFiles) {
    $relative = $file.FullName.Substring($PackageRoot.Length + 1).Replace([char]92, '/')
    $text = [System.IO.File]::ReadAllText($file.FullName)
    if ($text.Contains([string][char]92)) {
        $failures.Add("barra-inversa-en-dofile: $relative")
    }
    if ($text.Contains('MDt')) {
        $failures.Add("deriva-mayusculas-MDt: $relative")
    }
}

$annexPath = Join-Path $PackageRoot 'ANEXO1_DOFILES_TABLE.md'
if (Test-Path -LiteralPath $annexPath) {
    $badRows = @(
        Get-Content -LiteralPath $annexPath |
            Where-Object { $_ -like '|*' } |
            Where-Object { (($_.ToCharArray() | Where-Object { $_ -eq '|' }).Count) -ne 8 }
    )
    if ($badRows.Count -gt 0) {
        $failures.Add("tabla-anexo-columnas")
    }
}
else {
    $failures.Add("tabla-anexo-ausente")
}

if ($failures.Count -gt 0) {
    $failures | Sort-Object -Unique | ForEach-Object { Write-Error $_ }
    exit 1
}

Write-Output "PASS paquete publico"
