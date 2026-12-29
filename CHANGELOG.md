# Changelog

Todos los cambios notables de **Memorix** se documentan en este archivo.

## [0.2.0] - 2026-12-29

### Añadido
- **Nueva sección Escuela (Profesor animado con Flutter Flame)**:
  - Motor `ProfessorClassroomGame` (`flame`) con **20 animaciones modernas y expresivas** del *Prof. Memo*: `greeting`, `explaining`, `eureka`, `thinking`, `warning`, `coffee`, `celebrating`, `mindBlown`, `coding`, `detective`, `laughing`, `sleepy`, `superhero`, `magic`, `scientist`, `music`, `stopwatch`, `trophy`, `reading` y `rocket`.
  - Escenario interactivo (toca para lanzar chispas/reacción) con pizarra inteligente reactiva y boca sincronizada con el texto.
  - **Cuadrante de diálogo moderno estilo RPG** debajo de la animación con efecto máquina de escribir, flecha animada pulsante para continuar, botón Anterior, atajos de teclado (`Espacio`, `Enter`, `←`, `→`) y acceso directo a Flashcards/Juegos al finalizar.
  - **19 clases precargadas** (`assets/data/school_lessons.json`), una por cada temario existente en las 5 temáticas.
- **2 nuevos minijuegos educativos conectados a los JSON locales**:
  - **Quiz Contrarreloj**: test de 4 opciones con reloj de 20s, bonificación por rapidez, rachas, cambio de dirección (Concepto ↔ Definición) y repaso de fallos.
  - **Verdadero o Falso Express**: ráfaga rápida con 3 vidas (corazones), rachas y corrección educativa mostrando la definición real.
- **Creador de Clases de Escuela**:
  - Editor visual para añadir/reordenar diálogos eligiendo cualquiera de las 20 animaciones de Flame y el texto de la pizarra en cada paso, con prueba inmediata en el aula.
  - Modo JSON de Escuela (importar `.json`, plantilla, formateo y validación en tiempo real).
- **Documentación Dartdoc completa** y comentarios explicativos en español en todos los archivos Dart del proyecto.

### Corregido y optimizado
- **Protección contra desbordamientos (`RenderFlex overflow`)**: blindaje completo con `Wrap`, `Expanded` y `Flexible` en Escuela (`"19 clases disponibles"`), Temáticas, Juegos, Crear, Perfil y Aula del Profesor, validado con test automatizado a `320×640`.
- **Carga instantánea de iconos y pestaña Escuela**: sustitución de `GridView(shrinkWrap: true)` por `CustomScrollView` + `SliverGrid` (carga perezosa), navegación con `IndexedStack` para mantener las pestañas precargadas en memoria e inicialización síncrona del escenario Flame.

### Mejorado
- **Editor visual por defecto**: al entrar en *Crear*, ahora abre directamente en el **Creador Visual (sin JSON)** tanto para Tarjetas como para Clases de Escuela, manteniendo el **Modo JSON** como segunda pestaña.
- **Interfaz más moderna y animada**: transiciones suaves `AnimatedSwitcher` entre pestañas, animación escalonada de tarjetas en Temáticas y acceso directo a la clase del profesor desde el detalle de cada temática.

## [0.1.0] - 2026-12-29

### Añadido
- Proyecto base multiplataforma en Flutter (`memorix`).
- Integración de las 5 temáticas iniciales y 19 archivos JSON locales (`930` tarjetas en total) en `assets/data/`.
- Pantalla de **Temáticas** con búsqueda, estadísticas globales y creación de nuevas temáticas personalizadas.
- Pantalla de **Detalle de Temática** con vista previa/copia de JSON y acceso directo a estudio y juegos.
- Pantalla de **Flashcards** con animación 3D, barra de progreso, mezcla, reinicio y atajos de teclado.
- **Editor Dual de JSON**:
  - Importar desde archivo `.json` o pegar código con validación en vivo y formateo.
  - Creador visual de temarios con generación y copia de JSON compatible.
- **Zona de Juegos**:
  - *Conectar Conceptos* (por rondas, aciertos, fallos y puntuación).
  - *Cartas Boca Abajo* (memoria de parejas Concepto <-> Definición con dificultad configurable).
- **Perfil de usuario** persistido localmente (nombre editable, puntos, nivel, partidas, tarjetas repasadas y progreso por temática).
- Pruebas unitarias y de widgets (`test/widget_test.dart`).
