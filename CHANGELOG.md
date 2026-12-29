# Changelog

Todos los cambios notables de **Memorix** se documentan en este archivo.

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
