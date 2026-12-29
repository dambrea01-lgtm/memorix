# Memorix (v0.2.0)

**Memorix** es una aplicación multiplataforma desarrollada con **Flutter** para memorizar conceptos clave de diferentes temáticas mediante **tarjetas de estudio (flashcards)** y **minijuegos interactivos**, cargando todos los datos a nivel local a partir de archivos **JSON**.

---

## Características principales (v0.2.0)

- **Sección Escuela con Flutter Flame**:
  - Clases interactivas explicadas por el **Prof. Memo** con **20 animaciones modernas y graciosas** (`greeting`, `explaining`, `eureka`, `thinking`, `warning`, `coffee`, `celebrating`, `mindBlown`, `coding`, `detective`, `laughing`, `sleepy`, `superhero`, `magic`, `scientist`, `music`, `stopwatch`, `trophy`, `reading`, `rocket`), pizarra inteligente dinámica y efectos de partículas.
  - **Cuadrante de diálogos moderno estilo RPG** debajo de la animación con efecto máquina de escribir y flecha animada para continuar.
  - **19 clases precargadas** en `assets/data/school_lessons.json` (una para cada temario) + soporte para crear tus propias clases visuales o en JSON.
- **4 Minijuegos Educativos conectados a tus JSON**:
  - *Conectar Conceptos*, *Cartas Boca Abajo (Memoria)*, *Quiz Contrarreloj (4 opciones + reloj)* y *Verdadero o Falso Express (3 vidas)*.
- **Editor Visual por defecto (Tarjetas y Escuela) + Modo JSON**:
  - Abre por defecto en el **Creador Visual (sin JSON)** tanto para Tarjetas de Estudio como para Clases de Escuela (diálogos + selector de animación).
  - Mantiene el **Modo JSON** como segunda pestaña para importar archivos `.json`, pegar código, validar o exportar.

- **Multiplataforma**: preparada para Android, iOS, Web, Windows, macOS y Linux con navegación adaptativa (`NavigationBar` en móvil y `NavigationRail` en escritorio/web).
- **Gestión por Temáticas -> Temas -> Tarjetas**:
  - Incluye **5 temáticas precargadas** con **19 temarios** y **930 tarjetas** listas para estudiar (*English in Use*, *Flutter & Dart*, *Hack Leaks*, *Java Avanzado* y *Linux & systemd*).
  - Permite crear nuevas temáticas personalizadas con icono y color propios.
- **Modo Estudio (Flashcards 3D)**:
  - Volteo animado Concepto <-> Definición, barra de progreso, mezcla aleatoria, reinicio, soporte de teclado (`Espacio`, `←`, `→`) y consejo *Modo profesor*.
- **Editor Dual de JSON**:
  1. **Importar / Código JSON**: cargar archivos `.json` desde tu dispositivo o pegar JSON directamente, con validación en tiempo real, formateador y plantilla de ejemplo.
  2. **Creador Visual de JSON**: crear o editar temarios mediante formulario (metadatos + tarjetas Concepto/Definición) con vista previa y copia del JSON generado.
- **Zona de Juegos (Set extensible)**:
  - **Conectar Conceptos**: empareja términos con definiciones por rondas con aciertos, fallos y puntuación.
  - **Cartas Boca Abajo (Memoria)**: voltea cartas boca abajo y conecta cada concepto con su definición.
- **Perfil Local del Usuario**:
  - Puntuación acumulada, nivel, estadísticas de repaso/juegos y base de progreso por temática preparada para el sistema de desbloqueos.

---

## Estructura del proyecto

```text
memorix_app/
├── assets/
│   └── data/
│       ├── catalog.json              # Índice maestro de temáticas y temarios precargados
│       ├── english_in_use/           # JSONs de English in Use
│       ├── flutter/                  # JSONs de Flutter & Dart
│       ├── hack_leaks/               # JSONs de Hack Leaks
│       ├── java_avanzado/            # JSONs de Java Avanzado
│       └── linux_systemd/            # JSONs de Linux & systemd
├── lib/
│   ├── core/
│   │   ├── constants/app_icons.dart  # Iconos y paleta de colores para temáticas
│   │   └── theme/app_theme.dart      # Tema Material 3 de Memorix
│   ├── data/
│   │   └── memorix_repository.dart   # Carga de assets, validación JSON y persistencia local
│   ├── models/                       # Flashcard, StudyTopic, StudyCategory, UserProfile
│   ├── state/
│   │   └── memorix_store.dart        # Estado reactivo de la aplicación
│   ├── screens/
│   │   ├── home_shell.dart           # Shell responsive (Temáticas, Juegos, Editor, Perfil)
│   │   ├── categories_screen.dart    # Catálogo y creación de temáticas
│   │   ├── category_detail_screen.dart # Temarios por temática
│   │   ├── flashcards_screen.dart    # Tarjetas interactivas 3D
│   │   ├── games_hub_screen.dart     # Hub de minijuegos y roadmap
│   │   ├── json_editor_screen.dart   # Editor dual (Importar JSON + Creador Visual)
│   │   ├── profile_screen.dart       # Puntuación, nivel y progreso de desbloqueo
│   │   └── games/
│   │       ├── match_connect_game_screen.dart  # Juego: Conectar Conceptos
│   │       └── memory_flip_game_screen.dart    # Juego: Cartas Boca Abajo
│   └── main.dart
├── test/
│   └── widget_test.dart              # Tests de parser JSON, assets y navegación
├── CHANGELOG.md
└── pubspec.yaml
```

---

## Formato JSON de un temario

Cada temario local sigue esta estructura compatible con tus archivos originales:

```json
{
  "metadata": {
    "course": "Flutter & Dart",
    "section": "dart-essentials",
    "title": "02. Dart Essentials",
    "description": "Conceptos fundamentales del lenguaje Dart."
  },
  "cards": [
    {
      "id": 1,
      "concept": "Null Safety",
      "definition": "Característica de Dart que evita errores de referencia nula en tiempo de compilación."
    }
  ]
}
```

---

## Cómo ejecutar el proyecto

```bash
flutter pub get
flutter run -d chrome    # Ejecutar en Web (Chrome)
flutter run -d windows   # Ejecutar en Windows Desktop
flutter test             # Ejecutar tests automatizados
flutter analyze          # Análisis estático del código
```

---

## Hoja de ruta (Roadmap)

- **v0.1.0** *(Actual)*: Estructura multiplataforma, 5 temáticas con 930 flashcards locales, Editor dual de JSON, juegos *Conectar Conceptos* y *Cartas Boca Abajo*, perfil local con puntuación y nivel.
- **v0.2.0**: Sistema de desbloqueo de temarios por puntos/logros, racha diaria, nuevos minijuegos (*Quiz Contrarreloj* y *Verdadero o Falso*).
- **v0.3.0**: Repaso espaciado (SRS), modo *Mix Multitemática*, exportación/importación de backups completos y modo oscuro.
