# Hub de Clubes ESCOM-IPN

Aplicación móvil y web desarrollada con Flutter para consultar los clubes extracurriculares de la Escuela Superior de Cómputo (ESCOM) del Instituto Politécnico Nacional (IPN).

El sistema permite a los estudiantes explorar los clubes disponibles, consultar su información, registrarse e iniciar sesión.

```
Flutter (app)  ──HTTP/JSON──▶  mobile-api (Node.js + Express + Prisma)  ──▶  PostgreSQL
```

## Tecnologías utilizadas

- **Flutter:** framework para el desarrollo multiplataforma.
- **Dart:** lenguaje de programación.
- **mobile-api:** API REST propia del equipo (repositorio aparte) para autenticación, usuarios y clubes.
- **http:** peticiones a la API.
- **flutter_secure_storage:** guarda el token de sesión en el dispositivo.
- **Visual Studio Code:** entorno de desarrollo.
- **Git y GitHub:** control de versiones y colaboración.

## Funcionalidades implementadas

### Estudiantes

- Registro de cuentas (`POST /api/auth/registro`).
- Inicio y cierre de sesión (`POST /api/auth/login`, `POST /api/auth/logout`).
- Sesión persistente al abrir la app (`GET /api/auth/me`).
- Recuperación de contraseña con código de 6 dígitos (`/api/auth/recuperar`, `/recuperar/verificar` y `/restablecer`).
- Consulta del catálogo de clubes (`GET /api/clubs`).
- Búsqueda de clubes y responsables.
- Filtrado por categoría.
- Consulta de detalles de cada club.
- Consulta del perfil del usuario.

## Requisitos previos

Para ejecutar el proyecto se necesita:

- Windows 10 u 11, macOS o Linux.
- Git instalado.
- Flutter SDK instalado.
- Dart SDK (incluido con Flutter).
- Visual Studio Code.
- Extensiones de Flutter y Dart para VS Code.
- La API `mobile-api` corriendo en local con Docker (ver su README).

Para ejecutar en Android también se necesita Android Studio, Android SDK y un emulador o dispositivo físico.

## 1. Clonar el repositorio

```bash
git clone https://github.com/PalomaHCid/appClubs.git
cd appClubs
```

Abrir el proyecto en Visual Studio Code:

```bash
code .
```

## 2. Verificar la instalación de Flutter

Ejecutar:

```bash
flutter doctor
```

Comprobar que Flutter y Dart estén instalados correctamente.

Para consultar la versión instalada:

```bash
flutter --version
```

## 3. Instalar las dependencias

Desde la carpeta raíz del proyecto, ejecutar:

```bash
flutter pub get
```

Este comando descarga las dependencias declaradas en `pubspec.yaml`.

## 4. Conexión con la API

### Levantar la API

En el repositorio `mobile-api`:

```bash
docker compose up --build --watch
```

La API queda en `http://localhost:3001`. Comprueba que responde abriendo esa URL en el navegador.

### Configurar el front (`.env.dart`)

La configuración local vive en `lib/core/config/.env.dart`, que **no se sube a Git**. La primera vez, copia la plantilla:

```bash
cp lib/core/config/.env.example.dart lib/core/config/.env.dart
```

| Campo | Para qué sirve |
|---|---|
| `apiBaseUrl` | URL de la API con `/api`. En `null` se elige sola (ver `lib/core/config/api_config.dart`). Escríbela para un celular físico: `http://<IP-de-tu-PC>:3001/api` |
| `apiPort` | Puerto de la API local (`3001`) |
| `apiTimeout` | Tiempo máximo de espera por petición |

Notas:

- El emulador de Android ve tu PC en `10.0.2.2`, no en `localhost`.
- En Android, el HTTP sin TLS está permitido solo en debug (`android/app/src/debug/AndroidManifest.xml`).

### Módulo de red

Todas las peticiones pasan por `lib/core/network/`:

- `ApiClient`: arma la URL, envía JSON, agrega `Authorization: Bearer <token>` y devuelve solo `data` de `{ ok: true, data }`.
- `ApiException`: error listo para mostrar, con `message` y `details` tal como los envía el back (`{ ok: false, error: { message, details } }`), además de los casos sin conexión y tiempo agotado.
- Cualquier `401` en una petición con token cierra la sesión y manda al login.

Para mostrar errores en pantalla usa `ApiErrorView` (recuadro dentro de un formulario) o `showApiErrorSnackBar` (`lib/presentation/common/widgets/api_error_view.dart`).

## 5. Ejecutar en Chrome

Verificar los dispositivos disponibles:

```bash
flutter devices
```

Ejecutar la aplicación en Chrome:

```bash
flutter run -d chrome
```

## 6. Ejecutar en Android

La configuración de Android está incluida en el repositorio. No es necesario crear nuevamente la plataforma.

Para probar la aplicación:

1. Instalar Android Studio.
2. Instalar Android SDK y Android Emulator.
3. Crear un dispositivo virtual desde Device Manager.
4. Iniciar el emulador.
5. Verificar que Flutter lo reconozca:

```bash
flutter devices
```

Ejecutar la aplicación especificando el identificador del emulador:

```bash
flutter run -d ID_DEL_EMULADOR
```

Por ejemplo:

```bash
flutter run -d emulator-5554
```

La primera compilación puede tardar algunos minutos porque Gradle descargará las dependencias necesarias.

**Importante:** no compartir ni subir el archivo `android/local.properties`, ya que contiene rutas específicas de cada computadora. Cada integrante debe tener su propia configuración local de Android SDK.

## 7. Probar las funcionalidades

Con la API corriendo e iniciada la aplicación:

1. Seleccionar la opción de crear cuenta y llenar el formulario (nombre, apellidos, fecha de nacimiento, boleta de 10 dígitos, correo y contraseña de 8 a 72 caracteres).
2. Al crear la cuenta, la app inicia sesión automáticamente.
3. Consultar el catálogo de clubes.
4. Utilizar el buscador y los filtros de categoría.
5. Abrir los detalles de los clubes.
6. Consultar el perfil.
7. Cerrar sesión y volver a iniciarla.

Los errores que envía la API (por ejemplo, boleta ya registrada o contraseña incorrecta) se muestran dentro de cada formulario.

## 8. Comandos útiles de Flutter

Analizar el proyecto:

```bash
flutter analyze
```

Ejecutar las pruebas:

```bash
flutter test
```

Obtener dependencias:

```bash
flutter pub get
```

Limpiar archivos generados:

```bash
flutter clean
```

## Estructura general del proyecto

```text
appClubs/
│
├── android/
├── lib/
│   ├── core/
│   │   ├── config/        # .env.dart (local), .env.example.dart, api_config.dart
│   │   ├── network/       # ApiClient y ApiException
│   │   ├── router/        # rutas (go_router)
│   │   └── storage/       # token de sesión
│   ├── data/
│   │   ├── models/
│   │   └── repositories/  # llamadas a la API por recurso
│   ├── presentation/
│   │   ├── auth/
│   │   ├── clubs/
│   │   ├── common/        # widgets reutilizables (errores de la API)
│   │   ├── profile/
│   │   └── providers/
│   └── main.dart
│
├── test/
├── web/
├── pubspec.yaml
├── pubspec.lock
├── analysis_options.yaml
└── README.md
```

## Estado del proyecto

El proyecto se encuentra en desarrollo.

La recuperación de contraseña tiene tres pasos: pedir el código (`POST /api/auth/recuperar`), verificarlo (`POST /api/auth/recuperar/verificar`) y elegir la nueva contraseña (`POST /api/auth/restablecer`).

## Colaboración

Para colaborar con el proyecto:

1. Clonar el repositorio.
2. Actualizar la rama principal antes de comenzar:

```bash
git pull origin main
```

3. Crear una rama para los cambios:

```bash
git checkout -b nombre-de-la-funcionalidad
```

4. Realizar las modificaciones.
5. Verificar el funcionamiento con:

```bash
flutter analyze
```

6. Enviar los cambios mediante un Pull Request.

---

**Hub de Clubes ESCOM-IPN**  
Proyecto de desarrollo de software con Flutter y una API REST propia.
