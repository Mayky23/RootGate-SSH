#!/usr/bin/env bats
#
# Pruebas de RootGate SSH:  sudo bats tests/
#
# Usan el sshd real para leer la configuración, pero sobre una copia temporal.
# apt-get y systemctl se sustituyen por comandos falsos: no se toca el sistema.

setup() {
    [ "$(id -u)" -eq 0 ] || skip "hay que ejecutarlas como root"
    command -v sshd >/dev/null || skip "necesita openssh-server"

    SCRIPT="$BATS_TEST_DIRNAME/../root_ssh.sh"
    DIR="$(mktemp -d)"
    export SSHD_CONFIG="$DIR/sshd_config"
    mkdir "$DIR/bin" "$DIR/conf.d"
    for cmd in apt-get systemctl; do
        printf '#!/bin/bash\necho "%s $*" >> "%s/llamadas"\n' "$cmd" "$DIR" > "$DIR/bin/$cmd"
    done
    chmod +x "$DIR"/bin/*
    export PATH="$DIR/bin:$PATH"

    printf '%s\n' "Include $DIR/conf.d/*.conf" "#PermitRootLogin prohibit-password" "UsePAM yes" > "$SSHD_CONFIG"
}

teardown() {
    [ -z "${DIR:-}" ] || rm -r "$DIR"
}

efectivo() {
    sshd -T -f "$SSHD_CONFIG" -C user=root,host=localhost,addr=127.0.0.1 | awk -v k="$1" '$1 == k { print $2 }'
}

@test "habilita root por contraseña" {
    run bash "$SCRIPT"
    [ "$status" -eq 0 ]
    [ "$(efectivo permitrootlogin)" = "yes" ]
    [ "$(efectivo passwordauthentication)" = "yes" ]
    grep -q "systemctl restart ssh" "$DIR/llamadas"
}

@test "gana a 50-cloud-init.conf, que desactiva las contraseñas" {
    echo "PasswordAuthentication no" > "$DIR/conf.d/50-cloud-init.conf"
    run bash "$SCRIPT"
    [ "$status" -eq 0 ]
    [ "$(efectivo passwordauthentication)" = "yes" ]
}

@test "ejecutarlo dos veces no duplica el bloque" {
    bash "$SCRIPT"
    bash "$SCRIPT"
    [ "$(grep -c '^PermitRootLogin yes$' "$SSHD_CONFIG")" -eq 1 ]
}

@test "--revertir deja el fichero exactamente como estaba" {
    cp "$SSHD_CONFIG" "$DIR/original"
    bash "$SCRIPT"
    run bash "$SCRIPT" --revertir
    [ "$status" -eq 0 ]
    cmp "$SSHD_CONFIG" "$DIR/original"
}

@test "--revertir sin cambios previos no toca nada" {
    cp "$SSHD_CONFIG" "$DIR/original"
    run bash "$SCRIPT" --revertir
    [ "$status" -eq 0 ]
    cmp "$SSHD_CONFIG" "$DIR/original"
    [ ! -e "$DIR/llamadas" ]
}

@test "no aplica nada si la configuración no es válida" {
    echo "DirectivaInventada si" >> "$SSHD_CONFIG"
    cp "$SSHD_CONFIG" "$DIR/original"
    run bash "$SCRIPT"
    [ "$status" -ne 0 ]
    cmp "$SSHD_CONFIG" "$DIR/original"
    run grep "systemctl restart" "$DIR/llamadas"
    [ "$status" -ne 0 ]
}

@test "avisa si un bloque Match impide el acceso" {
    printf '%s\n' "Match User root" "    PasswordAuthentication no" >> "$SSHD_CONFIG"
    run bash "$SCRIPT"
    [ "$status" -ne 0 ]
    [[ "$output" == *"bloque Match"* ]]
}

@test "--sin-actualizar no llama a apt-get upgrade" {
    run bash "$SCRIPT" --sin-actualizar
    [ "$status" -eq 0 ]
    run grep upgrade "$DIR/llamadas"
    [ "$status" -ne 0 ]
}

@test "rechaza opciones desconocidas" {
    run bash "$SCRIPT" --nada
    [ "$status" -ne 0 ]
}
