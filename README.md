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
- Acceso a la configuración del proyecto Firebase.

Para ejecutar en Android también se necesita Android Studio, Android SDK y un emulador o dispositivo físico.

## 1. Clonar el repositorio

Abrir una terminal y ejecutar:

```bash
git clone URL_DEL_REPOSITORIO
```

Entrar a la carpeta del proyecto:

```bash
cd app_clubs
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

## 4. Configuración de Firebase

El proyecto utiliza Firebase Authentication y Cloud Firestore.

Para ejecutar correctamente la aplicación, se necesita una configuración Firebase correspondiente al proyecto.

### Configuración de Firebase

1. Crear o utilizar un proyecto en Firebase Console.
2. Registrar una aplicación Flutter/Web según la plataforma que se utilizará.
3. Configurar Firebase para Flutter.
4. Generar el archivo `lib/firebase_options.dart` mediante FlutterFire CLI.
5. Habilitar el método de autenticación **Correo electrónico/Contraseña** en Firebase Authentication.
6. Crear la base de datos de Cloud Firestore.
7. Configurar las reglas de seguridad correspondientes.

La aplicación utiliza las siguientes colecciones de Firestore:

| Colección | Descripción |
|---|---|
| `clubs` | Información de los clubes. |
| `users` | Perfiles de los estudiantes. |
| `applications` | Postulaciones de los estudiantes. |

**Importante:** si se utiliza un proyecto Firebase distinto, será necesario configurar sus propias credenciales, reglas de seguridad y documentos de clubes. Los integrantes deben tener autorización para utilizar el proyecto Firebase compartido o configurar uno propio.

No se deben subir archivos de cuentas de servicio, claves privadas ni credenciales administrativas al repositorio.

## 5. Ejecutar en Chrome (recomendado para las primeras pruebas)

Verificar los dispositivos disponibles:

```bash
flutter devices
```

Ejecutar la aplicación en Chrome:

```bash
flutter run -d chrome
```

La aplicación se abrirá automáticamente en el navegador.

## 6. Ejecutar en Android

Para probar la aplicación en Android:

1. Instalar Android Studio.
2. Instalar Android SDK y Android Emulator.
3. Crear un dispositivo virtual desde Device Manager.
4. Iniciar el emulador.
5. Verificar que Flutter lo reconozca:

```bash
flutter devices
```

Ejecutar la aplicación:

```bash
flutter run
```

Si hay varios dispositivos disponibles, especificar el identificador del emulador:

```bash
flutter run -d ID_DEL_EMULADOR
```

La configuración Android debe estar incluida en el repositorio para que los demás integrantes puedan compilar esta plataforma. Si todavía no está disponible, utilizar Chrome para las primeras pruebas.

## 7. Probar las funcionalidades

Una vez iniciada la aplicación:

1. Crear una cuenta de estudiante desde la pantalla de registro.
2. Iniciar sesión con las credenciales registradas.
3. Consultar el catálogo de clubes.
4. Utilizar el buscador.
5. Aplicar los filtros de categoría.
6. Abrir los detalles de los clubes.
7. Consultar el perfil del estudiante.
8. Entrar a la sección "Mis postulaciones".
9. Cerrar sesión.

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
flutter run
```

## Estructura general del proyecto

```text
app_clubs/
│
├── lib/
│   ├── data/
│   │   ├── models/
│   │   └── services/
│   │
│   ├── presentation/
│   │   ├── auth/
│   │   ├── applications/
│   │   ├── clubs/
│   │   └── profile/
│   │
│   ├── firebase_options.dart
│   └── main.dart
│
├── pubspec.yaml
├── pubspec.lock
└── README.md
```

## Estado del proyecto

El proyecto se encuentra en desarrollo.

Actualmente se han implementado y probado las funciones principales de autenticación, consulta de clubes, búsqueda, filtros, perfil y consulta de postulaciones.

La aplicación se ha ejecutado satisfactoriamente en Chrome y en un emulador Android durante las pruebas de desarrollo.

## Colaboración

Para colaborar con el proyecto:

1. Clonar el repositorio.
2. Crear una rama para los cambios.
3. Realizar las modificaciones.
4. Verificar el funcionamiento con `flutter analyze`.
5. Enviar los cambios mediante un Pull Request.

---

**Hub de Clubes ESCOM-IPN**  
Proyecto de desarrollo de software con Flutter y Firebase.
