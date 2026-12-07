# Fase 5: contratos de integración con eShok App Manager

## Objetivo
Definir un protocolo versionado y desacoplado para identificar instalaciones y negocios, solicitar vinculación y representar licencias y módulos sin convertir la conexión remota en dependencia para operar la tienda.

## Contratos
- Identidad de instalación y negocio con versión de protocolo.
- Solicitud de vinculación con nonce y expiración.
- Aprobación de vinculación identificada por instancia y clave del administrador.
- Registro de dispositivo.
- Estado de licencia y concesiones de módulos con vencimiento.
- Interfaz de transporte independiente de HTTP, WebSocket o método de conexión.
- Proveedor sin implementación remota; no simula conexión ni licencia activa.

## Ajustes de acceso incluidos
- Acceso exclusivamente mediante PIN o biometría.
- Nombre de usuario generado automáticamente desde el nombre visible y presentado en un selector.
- No se solicita escribir el nombre de usuario para iniciar sesión.
- Biometría exclusiva del rol Administrador.
- Activación/desactivación desde Configuración > Seguridad y acceso con confirmación de PIN.
- Propietario y demás roles utilizan PIN.

## Límites
- No se implementa conexión real, servidor, autenticación remota, licenciamiento efectivo ni sincronización.
- No se guardan tokens ni secretos remotos.
- La tienda sigue funcionando offline.
- Un entitlement no se considera autoridad hasta que se integre la verificación criptográfica del servicio real.

## Validación
Pruebas de protocolo, identidad, vigencia de licencias, generación de nombres, migración SQLite y autenticación. CI Android estricto y prueba física de biometría.
