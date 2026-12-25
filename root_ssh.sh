#!/bin/bash
#
# RootGate SSH - Habilita (o revierte) el acceso SSH de root por contraseña
# en Debian/Ubuntu. Pensado para laboratorios y máquinas temporales.

set -euo pipefail

VERSION="1.1"
SSHD_CONFIG="${SSHD_CONFIG:-/etc/ssh/sshd_config}"
MARCA_INICIO="# >>> RootGate SSH (no editar este bloque) >>>"
MARCA_FIN="# <<< RootGate SSH <<<"

ACCION="habilitar"
ACTUALIZAR=1

info()  { echo "[+] $*"; }
aviso() { echo "[!] $*"; }
error() { echo "[ERROR] $*" >&2; exit 1; }

uso() {
    cat <<EOF
RootGate SSH v$VERSION

Uso: sudo ./root_ssh.sh [opciones]

Sin opciones actualiza el sistema, instala OpenSSH Server si falta y permite
que root entre por SSH con contraseña.

  --sin-actualizar   No ejecuta 'apt upgrade'
  --revertir         Deshace el cambio y deja SSH como estaba
  --estado           Muestra la configuración que SSH aplica ahora a root
  -h, --help         Muestra esta ayuda
EOF
}

# Valor que sshd aplica de verdad a root, después de leer todos los ficheros.
valor_efectivo() {
    sshd -T -f "$SSHD_CONFIG" -C user=root,host=localhost,addr=127.0.0.1 2>/dev/null |
        awk -v clave="$1" '$1 == clave { print $2; exit }'
}

mostrar_estado() {
    echo "    PermitRootLogin        : $(valor_efectivo permitrootlogin)"
    echo "    PasswordAuthentication : $(valor_efectivo passwordauthentication)"
}

ssh_instalado() {
    [ "$(dpkg-query -W -f='${db:Status-Status}' openssh-server 2>/dev/null)" = "installed" ]
}

instalar() {
    export DEBIAN_FRONTEND=noninteractive
    if [ "$ACTUALIZAR" -eq 1 ]; then
        info "Actualizando el sistema (apt-get update y upgrade)"
        apt-get update
        apt-get upgrade -y
    fi
    if ssh_instalado; then
        info "OpenSSH Server ya está instalado"
    else
        info "Instalando OpenSSH Server"
        [ "$ACTUALIZAR" -eq 1 ] || apt-get update
        apt-get install -y openssh-server
    fi
}

# Escribe la configuración sin el bloque de RootGate.
sin_bloque() {
    awk -v ini="$MARCA_INICIO" -v fin="$MARCA_FIN" '
        $0 == ini { dentro = 1; next }
        $0 == fin { dentro = 0; next }
        !dentro
    ' "$SSHD_CONFIG"
}

# sshd se queda con el primer valor que encuentra. Por eso el bloque va al principio:
# así gana a los ficheros de sshd_config.d (p. ej. 50-cloud-init.conf).
con_bloque() {
    printf '%s\n' "$MARCA_INICIO" "PermitRootLogin yes" "PasswordAuthentication yes" "UsePAM yes" "$MARCA_FIN"
    sin_bloque
}

# Comprueba el fichero nuevo antes de ponerlo en su sitio y guarda una copia del anterior.
aplicar() {
    local generador="$1" nuevo copia
    nuevo="$(mktemp "${SSHD_CONFIG}.XXXXXX")"
    # shellcheck disable=SC2064
    trap "rm -f '$nuevo'" EXIT
    "$generador" > "$nuevo"

    mkdir -p /run/sshd
    sshd -t -f "$nuevo" || error "La configuración resultante no es válida. No se ha cambiado nada."

    copia="${SSHD_CONFIG}.bak.$(date +%Y%m%d-%H%M%S)"
    cp -p "$SSHD_CONFIG" "$copia"
    info "Copia de seguridad: $copia"
    cat "$nuevo" > "$SSHD_CONFIG"   # Conserva dueño y permisos.
}

reiniciar_ssh() {
    info "Aplicando los cambios en el servicio SSH"
    systemctl enable ssh
    systemctl restart ssh
}

habilitar() {
    instalar
    [ -f "$SSHD_CONFIG" ] || error "No existe $SSHD_CONFIG"

    info "Configurando SSH para permitir root por contraseña"
    aplicar con_bloque
    reiniciar_ssh

    if [ "$(valor_efectivo permitrootlogin)" != "yes" ] || [ "$(valor_efectivo passwordauthentication)" != "yes" ]; then
        aviso "Hay otra directiva (quizá un bloque Match) que lo impide. Valores actuales:"
        mostrar_estado
        error "Root no podrá entrar por contraseña hasta que se corrija."
    fi

    info "Acceso SSH de root por contraseña habilitado"
    if [ "$(passwd -S root 2>/dev/null | awk '{ print $2 }')" != "P" ]; then
        aviso "Root no tiene contraseña: defínela con 'passwd root' o no podrás entrar."
    fi
    aviso "No lo uses en servidores expuestos a Internet."
    aviso "Cuando termines, deshazlo con: sudo $0 --revertir"
}

revertir() {
    [ -f "$SSHD_CONFIG" ] || error "No existe $SSHD_CONFIG"
    if ! grep -qxF "$MARCA_INICIO" "$SSHD_CONFIG"; then
        info "No hay ningún cambio de RootGate que deshacer."
        aviso "Si usaste la versión 1.0, restaura tu copia ${SSHD_CONFIG}.bak.<fecha>"
        return
    fi
    aplicar sin_bloque
    reiniciar_ssh
    info "Cambio deshecho. SSH vuelve a aplicar a root:"
    mostrar_estado
}

main() {
    while [ $# -gt 0 ]; do
        case "$1" in
            --sin-actualizar) ACTUALIZAR=0 ;;
            --revertir)       ACCION="revertir" ;;
            --estado)         ACCION="estado" ;;
            -h|--help)        uso; exit 0 ;;
            *)                uso >&2; error "Opción desconocida: $1" ;;
        esac
        shift
    done

    [ "$(id -u)" -eq 0 ] || error "Ejecuta el script como root (sudo ./root_ssh.sh)"

    if [ "$ACCION" = "habilitar" ]; then
        command -v apt-get >/dev/null || error "Solo funciona en Debian, Ubuntu y derivadas."
    else
        command -v sshd >/dev/null || error "OpenSSH Server no está instalado."
    fi

    case "$ACCION" in
        habilitar) habilitar ;;
        revertir)  revertir ;;
        estado)    mkdir -p /run/sshd; mostrar_estado ;;
    esac
}

main "$@"
