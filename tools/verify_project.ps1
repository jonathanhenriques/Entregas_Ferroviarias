param(
    [string]$GodotPath = '',
	[ValidateSet('', 'WASAPI', 'Dummy')][string]$AudioDriver = '',
    [switch]$Capture,
    [switch]$Export
)

$ErrorActionPreference = 'Stop'
$taskRoot = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).Path
if (-not $GodotPath) {
    $taskCommand = Get-Command godot, godot4 -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $taskCommand) {
        throw 'Informe -GodotPath com o caminho completo da Godot 4.6.'
    }
    $GodotPath = $taskCommand.Source
}
if (-not (Test-Path -LiteralPath $GodotPath -PathType Leaf)) {
    throw "Godot não encontrada: $GodotPath"
}
$taskBuild = Join-Path $taskRoot 'build'
New-Item -ItemType Directory -Path $taskBuild -Force | Out-Null

function Invoke-GodotCheck([string]$Name, [string[]]$Arguments) {
    $taskLog = Join-Path $taskBuild ($Name + '.log')
	$taskArguments = $Arguments
	if ($AudioDriver -and '--headless' -notin $Arguments) {
		$taskArguments = @('--audio-driver', $AudioDriver) + $Arguments
	}
    & $GodotPath --path $taskRoot @taskArguments *> $taskLog
    $taskExitCode = $LASTEXITCODE
    $taskErrors = Select-String -LiteralPath $taskLog -Pattern 'SCRIPT ERROR|^ERROR:'
    Get-Content -LiteralPath $taskLog -Tail 4
    if ($taskExitCode -ne 0 -or $taskErrors) {
        throw "A verificação $Name falhou. Veja $taskLog"
    }
}

Invoke-GodotCheck 'campaign' @('--headless', '--script', 'res://tests/test_campaign.gd')
Invoke-GodotCheck 'restoration' @('--headless', '--script', 'res://tests/test_restoration.gd')
Invoke-GodotCheck 'municipal' @('--headless', '--script', 'res://tests/test_municipal.gd')
Invoke-GodotCheck 'journey' @('--headless', '--script', 'res://tests/test_journey.gd')
Invoke-GodotCheck 'parcel_scale' @('--headless', '--script', 'res://tests/test_parcel_scale.gd')
Invoke-GodotCheck 'display_input' @('--headless', '--script', 'res://tests/test_display_input.gd')
Invoke-GodotCheck 'settings_audio' @('--headless', '--script', 'res://tests/test_settings_audio.gd')
Invoke-GodotCheck 'view_previews' @('--headless', '--script', 'res://tests/test_editor_preview.gd')
Invoke-GodotCheck 'interface' @('--headless', '--script', 'res://tests/ui_review.gd')
if ($Capture) {
    Invoke-GodotCheck 'interface_rendered' @('--script', 'res://tests/ui_review.gd', '--', '--capture')
    Invoke-GodotCheck 'display_input_rendered' @('--script', 'res://tests/test_display_input.gd')
    Invoke-GodotCheck 'audio_rendered' @('--script', 'res://tests/test_settings_audio.gd')
}
if ($Export) {
    New-Item -ItemType Directory -Path (Join-Path $taskBuild 'windows') -Force | Out-Null
    Invoke-GodotCheck 'export' @('--headless', '--export-release', 'Windows', 'build/windows/Trilhos do Amanha.exe')
	& (Join-Path $PSScriptRoot 'verify_distribution.ps1') -GodotPath $GodotPath
}
Write-Output 'Todas as verificações solicitadas passaram.'
