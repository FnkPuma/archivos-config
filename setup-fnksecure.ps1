# =========================================================
# Script de creacion de OUs, Grupos y Usuarios - fnksecure.local
# Ejecutar en DC01-FNK como Administrador
# =========================================================

Import-Module ActiveDirectory

$domain = "DC=fnksecure,DC=local"
$sedes = @("Sede-Central", "Sede-Sucursal")
$departamentos = @("Gerencia", "TI", "Operaciones")

# --- 1. Crear OU raiz Grupos ---
New-ADOrganizationalUnit -Name "Grupos" -Path $domain -ProtectedFromAccidentalDeletion $true
Write-Host "OU 'Grupos' creada" -ForegroundColor Green

# --- 2. Crear estructura de Sedes > Departamentos > Usuarios/Equipos ---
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

# --- 4. Crear usuarios de prueba (1 por departamento, en cada sede) ---
$usuariosPrueba = @{
    "Sede-Central"  = @{ "Gerencia" = "Carlos Mendoza"; "TI" = "Lucia Vargas"; "Operaciones" = "Pedro Quispe" }
    "Sede-Sucursal" = @{ "Gerencia" = "Ana Torres";     "TI" = "Jorge Flores"; "Operaciones" = "Maria Choque" }
}

$pwd = ConvertTo-SecureString "Fnk$ecure2026!" -AsPlainText -Force

foreach ($sede in $usuariosPrueba.Keys) {
    foreach ($depto in $usuariosPrueba[$sede].Keys) {
        $nombreCompleto = $usuariosPrueba[$sede][$depto]
        $partes = $nombreCompleto -split " "
        $nombre = $partes[0]
        $apellido = $partes[1]
        $sam = ($nombre.Substring(0,1) + $apellido).ToLower()
        $userPath = "OU=Usuarios,OU=$depto,OU=$sede,$domain"

        New-ADUser -Name $nombreCompleto `
            -GivenName $nombre -Surname $apellido `
            -SamAccountName $sam -UserPrincipalName "$sam@fnksecure.local" `
            -Path $userPath -AccountPassword $pwd -Enabled $true `
            -ChangePasswordAtLogon $true

        $grupoDestino = "GG_$depto"
        Add-ADGroupMember -Identity $grupoDestino -Members $sam
        Write-Host "Usuario '$sam' creado en $sede/$depto y agregado a $grupoDestino" -ForegroundColor Yellow
    }
}

Write-Host "`n=== Proceso completado para fnksecure.local ===" -ForegroundColor Magenta
