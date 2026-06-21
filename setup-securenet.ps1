# =========================================================
# Script de creacion de OUs, Grupos y Usuarios - securenet.local
# Ejecutar en DC01-SECNET como Administrador
# (SecureNet solo tiene Sede-Central, sin sucursal)
# =========================================================

Import-Module ActiveDirectory

$domain = "DC=securenet,DC=local"
$sedes = @("Sede-Central")
$departamentos = @("Gerencia", "TI", "Operaciones")

# --- 1. Crear OU raiz Grupos ---
New-ADOrganizationalUnit -Name "Grupos" -Path $domain -ProtectedFromAccidentalDeletion $true
Write-Host "OU 'Grupos' creada" -ForegroundColor Green

# --- 2. Crear estructura de Sede > Departamentos > Usuarios/Equipos ---
foreach ($sede in $sedes) {
    New-ADOrganizationalUnit -Name $sede -Path $domain -ProtectedFromAccidentalDeletion $true
    $sedePath = "OU=$sede,$domain"
    Write-Host "OU '$sede' creada" -ForegroundColor Green

    foreach ($depto in $departamentos) {
        New-ADOrganizationalUnit -Name $depto -Path $sedePath -ProtectedFromAccidentalDeletion $true
        $deptoPath = "OU=$depto,$sedePath"

        New-ADOrganizationalUnit -Name "Usuarios" -Path $deptoPath -ProtectedFromAccidentalDeletion $true
        New-ADOrganizationalUnit -Name "Equipos" -Path $deptoPath -ProtectedFromAccidentalDeletion $true
        Write-Host "  -> $sede/$depto (Usuarios, Equipos) creada" -ForegroundColor Cyan
    }
}

# --- 3. Crear Grupos dentro de OU=Grupos ---
$gruposPath = "OU=Grupos,$domain"

New-ADGroup -Name "GG_Gerencia"   -GroupScope Global      -GroupCategory Security -Path $gruposPath
New-ADGroup -Name "GG_TI"         -GroupScope Global      -GroupCategory Security -Path $gruposPath
New-ADGroup -Name "GG_Operaciones" -GroupScope Global     -GroupCategory Security -Path $gruposPath
New-ADGroup -Name "GL_RecursosCompartidos" -GroupScope DomainLocal -GroupCategory Security -Path $gruposPath
New-ADGroup -Name "GL_BitLocker-PCs"       -GroupScope DomainLocal -GroupCategory Security -Path $gruposPath
Write-Host "Grupos creados en OU=Grupos" -ForegroundColor Green

# --- 4. Crear usuarios de prueba (1 por departamento) ---
$usuariosPrueba = @{
    "Gerencia"    = "Roberto Salas"
    "TI"          = "Diana Paredes"
    "Operaciones" = "Hugo Ramirez"
}

$pwd = ConvertTo-SecureString "Secure$Net2026!" -AsPlainText -Force

foreach ($depto in $usuariosPrueba.Keys) {
    $nombreCompleto = $usuariosPrueba[$depto]
    $partes = $nombreCompleto -split " "
    $nombre = $partes[0]
    $apellido = $partes[1]
    $sam = ($nombre.Substring(0,1) + $apellido).ToLower()
    $userPath = "OU=Usuarios,OU=$depto,OU=Sede-Central,$domain"

    New-ADUser -Name $nombreCompleto `
        -GivenName $nombre -Surname $apellido `
        -SamAccountName $sam -UserPrincipalName "$sam@securenet.local" `
        -Path $userPath -AccountPassword $pwd -Enabled $true `
        -ChangePasswordAtLogon $true

    $grupoDestino = "GG_$depto"
    Add-ADGroupMember -Identity $grupoDestino -Members $sam
    Write-Host "Usuario '$sam' creado en Sede-Central/$depto y agregado a $grupoDestino" -ForegroundColor Yellow
}

Write-Host "`n=== Proceso completado para securenet.local ===" -ForegroundColor Magenta
