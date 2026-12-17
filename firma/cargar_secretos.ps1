# Guarda en GitHub los secretos para subir a App Store (los mismos datos que usa Maqueta Obra).
# Lo ejecuta el usuario: son sus credenciales. No guarda nada en el repositorio.
# Uso (desde la carpeta del repositorio):
#   powershell -ExecutionPolicy Bypass -File firma\cargar_secretos.ps1 -TeamId XXXXXXXXXX -KeyId XXXXXXXXXX -IssuerId xxxxxxxx-xxxx-... -P8 C:\ruta\AuthKey_XXXXXXXXXX.p8
param(
    [Parameter(Mandatory)][string]$TeamId,
    [Parameter(Mandatory)][string]$KeyId,
    [Parameter(Mandatory)][string]$IssuerId,
    [Parameter(Mandatory)][string]$P8
)
$ErrorActionPreference = 'Stop'
if (-not (Test-Path $P8)) { throw "No existe $P8" }
Set-Location (Split-Path $PSScriptRoot)
$TeamId   | gh secret set TEAM_ID
$KeyId    | gh secret set ASC_KEY_ID
$IssuerId | gh secret set ASC_ISSUER_ID
Get-Content $P8 -Raw | gh secret set ASC_KEY_P8
''
'Secretos guardados en GitHub:'
gh secret list
