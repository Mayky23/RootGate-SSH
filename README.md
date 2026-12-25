# RootGate SSH

![License](https://img.shields.io/badge/license-MIT-green)
![Bash](https://img.shields.io/badge/Bash-script-121011?logo=gnubash&logoColor=white)
![Platform](https://img.shields.io/badge/Debian%2FUbuntu-supported-A80030?logo=debian&logoColor=white)
![Version](https://img.shields.io/badge/version-1.0.0-blue)

> Habilita el acceso **SSH como root por contraseña** en Debian/Ubuntu con un solo comando, sin interacción manual.

---

## Descripción

**RootGate SSH** es un script Bash pensado para administradores de sistemas, laboratorios y entornos de pruebas o máquinas recién desplegadas que necesitan habilitar rápidamente el acceso SSH como `root`.

El script automatiza todo el proceso:

- Actualiza el sistema (`apt update && apt upgrade`).
- Instala OpenSSH Server si no está presente.
- Habilita y arranca el servicio SSH.
- Configura `sshd_config` para permitir el login de root por contraseña.
- Crea una copia de seguridad del archivo de configuración antes de modificarlo.
- Reinicia el servicio SSH.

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

El script crea un respaldo del `sshd_config` original en `/etc/ssh/sshd_config.bak.<timestamp>` por si necesitas revertir los cambios.

---

## Seguridad

> [!WARNING]
> Permitir el acceso SSH como root por contraseña **no es recomendable en entornos de producción expuestos a Internet**.

Recomendaciones:

- Úsalo solo en **entornos controlados**: laboratorios o máquinas temporales.
- Protege el servidor con un firewall.
- Cambia la contraseña de root inmediatamente.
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
├── root_ssh.sh     # Script principal de automatización
├── README.md
├── CHANGELOG.md
└── LICENSE
```

---

## Licencia

Distribuido bajo licencia [MIT](LICENSE). © 2026 Miguel Ángel Roldán de Haro ([Mayky23](https://github.com/Mayky23)).
