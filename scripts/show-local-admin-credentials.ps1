param(
  [switch]$Reveal
)

$credentialPath = Join-Path $PSScriptRoot '..\.local-secrets\superadmin-password.dpapi'
if (-not (Test-Path -LiteralPath $credentialPath)) {
  throw 'No existe la credencial cifrada. Ejecuta scripts/bootstrap-local-admin.mjs con Supabase local activo.'
}

if (-not $Reveal) {
  Write-Output 'La contraseña está cifrada con DPAPI. Vuelve a ejecutar con -Reveal para mostrarla en esta terminal.'
  exit 0
}

$encrypted = Get-Content -LiteralPath $credentialPath -Raw
$securePassword = ConvertTo-SecureString $encrypted
$pointer = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($securePassword)
try {
  Write-Output 'Usuario: superadmin@breicorp.local'
  Write-Output ('Contraseña: ' + [Runtime.InteropServices.Marshal]::PtrToStringBSTR($pointer))
} finally {
  [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($pointer)
}
