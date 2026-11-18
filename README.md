# Hub de Clubes ESCOM-IPN

Aplicación móvil y web desarrollada con Flutter para consultar los clubes extracurriculares de la Escuela Superior de Cómputo (ESCOM) del Instituto Politécnico Nacional (IPN).

El sistema permite a los estudiantes explorar los clubes disponibles, consultar su información, registrarse, iniciar sesión y gestionar sus postulaciones.

## Tecnologías utilizadas

- **Flutter:** framework para el desarrollo multiplataforma.
- **Dart:** lenguaje de programación.
- **Provider:** manejo de estado.
- **go_router:** navegación entre pantallas.
- **Supabase (próximamente):** base de datos, autenticación y almacenamiento de archivos (imágenes de perfil).
- **Visual Studio Code:** entorno de desarrollo.
- **Git y GitHub:** control de versiones y colaboración.

## Funcionalidades implementadas

### Estudiantes

- Registro de cuentas.
- Inicio y cierre de sesión.
- Recuperación de contraseña.
- Consulta del catálogo de clubes.
- Búsqueda de clubes y coordinadores.
- Filtrado por categoría.
- Consulta de detalles de cada club.
- Consulta del perfil del estudiante.
- Registro y consulta de postulaciones.
- Consulta del estado de las postulaciones.

### Información de los clubes

El catálogo contempla seis clubes:

1. Club de Mini-Robótica.
2. Club de Algoritmia (ACM Student Chapter).
3. Club de Bio-Robótica.
4. Developer Student Club ESCOM-IPN.
5. Club de Seguridad y Hacking Ético.
6. Club de Ciencia de Datos (We Are Tukey).

La información de convocatorias, requisitos y horarios está sujeta a confirmación.

## Requisitos previos

Para ejecutar el proyecto se necesita:

- Windows 10 u 11, macOS o Linux.
- Git instalado.
- Flutter SDK instalado.
- Dart SDK (incluido con Flutter).
- Visual Studio Code.
- Extensiones de Flutter y Dart para VS Code.
- Conexión a Internet.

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

La versión utilizada durante el desarrollo es Flutter 3.47.3.

## 3. Instalar las dependencias

Desde la carpeta raíz del proyecto, ejecutar:

```bash
flutter pub get
```

Este comando descarga las dependencias declaradas en `pubspec.yaml`.

No es necesario instalar manualmente los paquetes uno por uno.

## 4. Datos de prueba (sin backend)

Por ahora el proyecto es **solo frontend**: no está conectado a ninguna base de datos. Los datos se simulan en memoria para poder trabajar las pantallas.

- Los clubes de ejemplo y la cuenta de prueba están en `lib/data/mock/mock_data.dart`.
- Puedes iniciar sesión con la cuenta de prueba de ese archivo o crear una cuenta nueva desde la app.
- **Todo se pierde al reiniciar la app** (cuentas creadas y postulaciones enviadas).
- La recuperación de contraseña no envía correos; solo muestra el mensaje de confirmación.

### Cómo se conectará el backend

La app depende de tres contratos (clases abstractas) en `lib/data/repositories/`:

| Contrato | Implementación actual |
|---|---|
| `AuthRepository` | `InMemoryAuthRepository` |
| `ClubRepository` | `InMemoryClubRepository` |
| `ApplicationRepository` | `InMemoryApplicationRepository` |

Para conectar Supabase se crearán nuevas implementaciones de esos contratos y se registrarán en `lib/main.dart`. Los providers y las pantallas no necesitan cambios.

## 5. Ejecutar en Chrome

Verificar los dispositivos disponibles:

```bash
flutter devices
```

Ejecutar la aplicación en Chrome:

```bash
flutter run -d chrome
```

La aplicación se abrirá automáticamente en el navegador con los datos de prueba.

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

Una vez iniciada la aplicación:

1. Iniciar sesión con la cuenta de prueba de `lib/data/mock/mock_data.dart`, o crear una cuenta nueva.
2. Consultar el catálogo de clubes.
3. Enviar una postulación a un club con convocatoria abierta.
4. Utilizar el buscador.
5. Aplicar los filtros de categoría.
6. Abrir los detalles de los clubes.
7. Consultar el perfil del estudiante.
8. Entrar a la sección "Mis postulaciones".
9. Cerrar sesión.

### Consideraciones sobre las postulaciones

Las convocatorias de los clubes deben estar confirmadas y abiertas para permitir el envío de postulaciones.

Los documentos adjuntos y las imágenes de perfil se guardarán en el almacenamiento de archivos de Supabase cuando se integre el backend.

## 8. Comandos útiles de Flutter

Analizar el proyecto:

```bash
flutter analyze
```

Obtener dependencias:

```bash
flutter pub get
```

Limpiar archivos generados:

```bash
flutter clean
```

Ejecutar en Chrome:

```bash
flutter run -d chrome
```

Ejecutar en Android:

```bash
flutter run -d ID_DEL_EMULADOR
```

## Estructura general del proyecto

```text
appClubs/
│
├── android/
│   ├── app/
│   │   └── src/
│   ├── gradle/
│   ├── gradlew
│   ├── gradlew.bat
│   └── build.gradle.kts
│
├── lib/
│   ├── core/
│   │   └── router/              ← rutas (go_router)
│   ├── data/
│   │   ├── mock/                ← datos de prueba
│   │   ├── models/
│   │   └── repositories/        ← contratos + implementaciones en memoria
│   ├── presentation/
│   │   ├── providers/           ← estado de la app (Provider)
│   │   ├── auth/
│   │   ├── applications/
│   │   ├── clubs/
│   │   └── profile/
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

Actualmente el proyecto funciona solo como frontend con datos de prueba. El siguiente paso es conectar Supabase como base de datos, autenticación y almacenamiento de imágenes.

La aplicación se ha ejecutado satisfactoriamente en Chrome y en un emulador Android durante las pruebas de desarrollo.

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
Proyecto de desarrollo de software con Flutter.
