# RootGate SSH

![License](https://img.shields.io/badge/license-MIT-green)
![Bash](https://img.shields.io/badge/Bash-script-121011?logo=gnubash&logoColor=white)
![Platform](https://img.shields.io/badge/Debian%2FUbuntu-supported-A80030?logo=debian&logoColor=white)
![Version](https://img.shields.io/badge/version-1.1-blue)

> Habilita el acceso **SSH como root por contraseña** en Debian/Ubuntu con un solo comando, sin interacción manual.

---

## Descripción

**RootGate SSH** es un script Bash pensado para administradores de sistemas, laboratorios y entornos de pruebas o máquinas recién desplegadas que necesitan habilitar rápidamente el acceso SSH como `root`.

El script automatiza todo el proceso:

- Actualiza el sistema (se puede omitir con `--sin-actualizar`).
- Instala OpenSSH Server si no está presente.
- Permite el login de root por contraseña, también en servidores cloud donde `50-cloud-init.conf` lo desactiva.
- Valida la configuración con `sshd -t` **antes** de aplicarla y guarda una copia de la anterior.
- Reinicia SSH y comprueba que el cambio tiene efecto de verdad.
- Avisa si root no tiene contraseña.
- Se puede deshacer con `--revertir`.

---

## Requisitos

- Sistema basado en **Debian / Ubuntu**.
- Ejecución como **root** (o con `sudo`).
- Conexión a Internet para instalar y actualizar paquetes.

---

## Uso

```bash
chmod +x root_ssh.sh
sudo ./root_ssh.sh
```

| Opción | Qué hace |
| --- | --- |
| *(ninguna)* | Actualiza el sistema, instala SSH si falta y habilita root por contraseña |
| `--sin-actualizar` | Lo mismo, sin `apt upgrade` |
| `--revertir` | Deshace el cambio y deja SSH como estaba |
| `--estado` | Muestra la configuración que SSH aplica ahora a root |
| `--help` | Muestra la ayuda |

El script solo añade un bloque marcado al principio de `/etc/ssh/sshd_config`, y antes guarda una copia en `/etc/ssh/sshd_config.bak.<fecha>`.

---

## Seguridad

> [!WARNING]
> Permitir el acceso SSH como root por contraseña **no es recomendable en entornos de producción expuestos a Internet**.

Recomendaciones:

- Úsalo solo en **entornos controlados**: laboratorios o máquinas temporales.
- Protege el servidor con un firewall.
- Usa una contraseña de root larga y única.
- Deshazlo con `sudo ./root_ssh.sh --revertir` en cuanto termines.
- En producción, usa **autenticación por clave SSH** en lugar de contraseña.

> [!IMPORTANT]
> El usuario `root` **debe tener una contraseña definida**; de lo contrario el acceso SSH fallará. Defínela con:
> ```bash
> passwd root
> ```

---

## Estructura

```
RootGate-SSH/
├── root_ssh.sh     # Script principal
├── tests/          # Pruebas (bats)
├── README.md
├── CHANGELOG.md
└── LICENSE
```

---

## Pruebas

```bash
sudo apt install bats
sudo bats tests/
```

Usan el `sshd` real para leer una configuración temporal. No modifican la del equipo.

---

## Licencia

Distribuido bajo licencia [MIT](LICENSE). © 2026 Miguel Ángel Roldán de Haro ([Mayky23](https://github.com/Mayky23)).
