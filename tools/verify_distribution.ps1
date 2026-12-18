param(
    [Parameter(Mandatory = $true)][string]$GodotPath
)

$ErrorActionPreference = 'Stop'
$taskRoot = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).Path
$taskExecutable = Join-Path $taskRoot 'build/windows/Trilhos do Amanha.exe'
$taskReview = Join-Path $env:TEMP ('trilhos-review-' + [guid]::NewGuid().ToString('N') + '.gd')
$taskPackedLog = Join-Path $taskRoot 'build/distribution_campaign.log'
$taskStartupLog = Join-Path $taskRoot 'build/distribution_startup.log'
if (-not (Test-Path -LiteralPath $GodotPath -PathType Leaf)) { throw 'Godot não encontrada.' }
if (-not (Test-Path -LiteralPath $taskExecutable -PathType Leaf)) { throw 'Exporte o jogo antes da revisão.' }

# Fora da árvore do projeto: recursos ausentes não podem ser supridos pelos fontes.
Copy-Item -LiteralPath (Join-Path $taskRoot 'tests/ui_review.gd') -Destination $taskReview
Push-Location -LiteralPath $env:TEMP
try {
    & $GodotPath --headless --main-pack $taskExecutable --script $taskReview *> $taskPackedLog
    $taskExit = $LASTEXITCODE
}
finally {
    Pop-Location
    Remove-Item -LiteralPath $taskReview
}
Get-Content -LiteralPath $taskPackedLog -Tail 3
if ($taskExit -ne 0 -or (Select-String -LiteralPath $taskPackedLog -Pattern 'SCRIPT ERROR|^ERROR:|WARNING:')) {
    throw "A campanha empacotada falhou: $taskPackedLog"
}

$taskProcess = Start-Process -FilePath $taskExecutable -ArgumentList @(
    '--headless', '--quit-after', '10', '--verbose', '--log-file', ('"' + $taskStartupLog + '"')
) -WindowStyle Hidden -PassThru
if (-not $taskProcess.WaitForExit(30000)) {
    Stop-Process -Id $taskProcess.Id
    throw 'A inicialização do executável não terminou.'
}
if ($taskProcess.ExitCode -ne 0 -or -not (Test-Path -LiteralPath $taskStartupLog)) {
    throw 'A inicialização do executável falhou.'
}
if (Select-String -LiteralPath $taskStartupLog -Pattern 'SCRIPT ERROR|^ERROR:|WARNING:') {
    throw "O executável registrou um erro: $taskStartupLog"
}
Write-Output 'Distribuição: três campanhas completas e inicialização standalone aprovadas.'
