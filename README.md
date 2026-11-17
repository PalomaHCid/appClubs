# Hub de Clubes ESCOM-IPN

Aplicación móvil y web desarrollada con Flutter para consultar los clubes extracurriculares de la Escuela Superior de Cómputo (ESCOM) del Instituto Politécnico Nacional (IPN).

El sistema permite a los estudiantes explorar los clubes disponibles, consultar su información, registrarse, iniciar sesión y gestionar sus postulaciones.

## Tecnologías utilizadas

- **Flutter:** framework para el desarrollo multiplataforma.
- **Dart:** lenguaje de programación.
- **Firebase Authentication:** autenticación de usuarios.
- **Cloud Firestore:** almacenamiento y consulta de información.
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

## 4. Configuración de Firebase (proyecto compartido)

**Todos los integrantes utilizarán el mismo proyecto Firebase del equipo. No deben crear proyectos Firebase individuales ni registrar aplicaciones nuevas.**

La aplicación está conectada al proyecto Firebase:

- **Nombre del proyecto:** AppClubESCOM.
- **ID del proyecto:** `appclubsescom`.
- **Autenticación:** correo electrónico y contraseña.
- **Base de datos:** Cloud Firestore.

### Configuración incluida en el repositorio

Los archivos de configuración ya se encuentran incluidos:

```text
lib/firebase_options.dart
android/app/google-services.json
```

Estos archivos permiten conectar las versiones web y Android con el proyecto Firebase compartido.

**Importante:**

- No eliminar ni modificar los archivos de configuración.
- No ejecutar `flutterfire configure`.
- No crear otro proyecto Firebase.
- No reemplazar la configuración por credenciales de otro proyecto.
- No subir claves privadas ni archivos de cuentas de servicio.

### Servicios de Firebase utilizados

| Servicio | Función |
|---|---|
| Firebase Authentication | Registro e inicio de sesión de estudiantes. |
| Cloud Firestore | Almacenamiento de clubes, perfiles y postulaciones. |

Las colecciones utilizadas son:

| Colección | Descripción |
|---|---|
| `clubs` | Información de los clubes. |
| `users` | Perfiles de los estudiantes registrados. |
| `applications` | Postulaciones de los estudiantes. |

### Acceso al proyecto Firebase

Para ejecutar la aplicación no es necesario tener acceso a Firebase Console.

Si algún integrante necesita consultar la configuración del proyecto desde Firebase Console, la responsable del proyecto podrá agregarlo desde:

**Firebase Console → Configuración del proyecto → Usuarios y permisos → Agregar miembro.**

Se recomienda asignar el rol **Visualizador** cuando únicamente necesite consultar el proyecto.

### Reglas de seguridad

El proyecto cuenta con reglas de seguridad en Cloud Firestore para proteger la información:

- Los usuarios pueden consultar su propio perfil.
- Los estudiantes pueden crear su propio perfil.
- Cada estudiante puede consultar sus propias postulaciones.
- Las postulaciones se registran asociadas al usuario autenticado.
- Los estudiantes no pueden modificar ni eliminar postulaciones directamente.

No modificar las reglas de seguridad para facilitar las pruebas sin autorización del equipo.

## 5. Ejecutar en Chrome

Verificar los dispositivos disponibles:

```bash
flutter devices
```

Ejecutar la aplicación en Chrome:

```bash
flutter run -d chrome
```

La aplicación se abrirá automáticamente en el navegador y utilizará el proyecto Firebase compartido.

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

1. Seleccionar la opción de crear cuenta.
2. Registrarse con un correo electrónico propio y una contraseña.
3. Iniciar sesión con las credenciales registradas.
4. Consultar el catálogo de clubes.
5. Utilizar el buscador.
6. Aplicar los filtros de categoría.
7. Abrir los detalles de los clubes.
8. Consultar el perfil del estudiante.
9. Entrar a la sección "Mis postulaciones".
10. Cerrar sesión.

### Consideraciones sobre las cuentas

Cada integrante debe crear su propia cuenta desde la aplicación.

Las cuentas se registrarán en el mismo proyecto Firebase compartido, pero cada estudiante tendrá su propio perfil y sus propios datos.

No compartir cuentas ni contraseñas entre integrantes.

### Consideraciones sobre las postulaciones

Las convocatorias de los clubes deben estar confirmadas y abiertas para permitir el envío de postulaciones.

Actualmente, la funcionalidad de documentos adjuntos se encuentra pendiente de integración con Firebase Storage.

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
│   │   ├── google-services.json
│   │   └── src/
│   ├── gradle/
│   ├── gradlew
│   ├── gradlew.bat
│   └── build.gradle.kts
│
├── lib/
│   ├── data/
│   │   ├── models/
│   │   └── services/
│   ├── presentation/
│   │   ├── auth/
│   │   ├── applications/
│   │   ├── clubs/
│   │   └── profile/
│   ├── firebase_options.dart
│   └── main.dart
│
├── test/
├── web/
├── firebase.json
├── pubspec.yaml
├── pubspec.lock
├── analysis_options.yaml
└── README.md
```

## Estado del proyecto

El proyecto se encuentra en desarrollo.

Actualmente se han implementado y probado las funciones principales de autenticación, consulta de clubes, búsqueda, filtros, perfil y consulta de postulaciones.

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
Proyecto de desarrollo de software con Flutter y Firebase.
