# Changelog

El formato sigue [Keep a Changelog](https://keepachangelog.com/es-ES/1.1.0/).

## [1.1] - 2026-12-25

### Corregido
- En servidores cloud el script decía que el acceso estaba habilitado, pero `sshd_config.d/50-cloud-init.conf` seguía desactivando las contraseñas. Ahora el cambio va al principio de `sshd_config` y tiene prioridad.
- Tampoco hacía nada si la directiva no aparecía ya en `sshd_config`, y podía modificar por error las que estaban dentro de un bloque `Match`.
- La configuración se valida con `sshd -t` antes de aplicarla: un error ya no puede dejar el servidor sin SSH.
- `openssh-server` desinstalado pero no purgado se tomaba por instalado.

### Añadido
- `--revertir`, `--estado`, `--sin-actualizar` y `--help`.
- Comprobación final de que SSH aplica el cambio, y aviso si root no tiene contraseña.
- Pruebas en `tests/`.

## 1.0 - 2026-01-17

- Primera versión: actualiza el sistema, instala OpenSSH Server y habilita root por contraseña.

[1.1]: https://github.com/Mayky23/RootGate-SSH/releases/tag/v1.1.0
