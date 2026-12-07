# Fase 4: usuarios, roles y autenticación local

## Objetivo
Proteger el acceso a la tienda con cuentas locales y permisos, sin depender de Internet ni de eShok App Manager.

## Implementación
- [x] Alta inicial de propietario, sin credenciales universales.
- [x] Usuarios locales con usuario único, contraseña y PIN.
- [x] Hash PBKDF2-HMAC-SHA256 con 120,000 iteraciones y salt aleatorio individual de 128 bits.
- [x] Bloqueo temporal de cinco minutos tras cinco intentos incorrectos.
- [x] Roles: propietario, administrador, cajero, inventario y consulta.
- [x] Catálogo de permisos por rol.
- [x] Alta y desactivación de usuarios.
- [x] Auditoría local de altas y cambios de estado.
- [x] Autenticación biométrica del sistema operativo solo para Administrador, sin almacenar huellas ni imágenes.
- [x] Sesión en memoria; se exige iniciar sesión al abrir de nuevo la aplicación.
- [x] Migración SQLite v4 a v5, conserva las tablas anteriores.
- [ ] Validación física Android de PIN, contraseña, biometría y migración.
- [ ] Validación iOS.
- [ ] Aplicación de permisos en cada acción operativa al implementar POS, inventario y reportes.

## Roles
| Rol | Permisos |
|---|---|
| Propietario | Todos |
| Administrador | Usuarios, ajustes, ventas, inventario y reportes |
| Cajero | Ventas |
| Inventario | Inventario |
| Consulta | Reportes |

## Seguridad
Las credenciales no se almacenan en texto plano. Contraseña de al menos diez caracteres y PIN de seis dígitos. Cinco intentos incorrectos activan un bloqueo de cinco minutos. La biometría solicita validación al sistema operativo. La sesión no se persiste en SQLite. La biometría se activa desde Configuración > Seguridad y acceso, tras confirmar el PIN del Administrador.

## Criterio de cierre
CI verde, migración comprobada en instalación existente, prueba de inicio de sesión y biometría en dispositivo físico, y permisos aplicados a las funciones operativas disponibles.
