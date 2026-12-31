# Changelog

Todos los cambios notables de **Memorix** se documentan en este archivo.

## [0.2.0] - 2026-12-29

### Añadido
- **Inicio de sesión animado, multiusuario y bóveda JSON cifrada por usuario**:
  - Pantalla principal de inicio completamente rediseñada (`AuthScreen`) con fondo degradado animado con orbes flotantes, logotipo oficial de **Memi**, insignias de funciones, tarjetas de usuario con avatares en degradado y botones creativos.
  - **Soporte multiusuario robusto**: al iniciar la app siempre muestra la lista de todos los usuarios registrados; puedes crear varias cuentas independientes, cambiar de usuario desde *Perfil* y desbloquear cada sesión con su propia contraseña.
  - **Política de contraseña segura**: el alta de usuario exige mínimo **8 caracteres, 1 mayúscula, 1 minúscula y 1 número**, con medidor de fortaleza en vivo, chips de verificación y confirmación de contraseña (`LocalCryptoService.evaluatePassword`).
  - **Archivo JSON local cifrado por usuario (`memorix_user_<id>.vault.json`)**: además de cifrar las credenciales, ahora **todos los datos del usuario** (asignaturas, temarios, tarjetas, clases del Profesor Memo y perfil) se guardan cifrados en un archivo `.vault.json` local derivado con su contraseña (SHA-256-CTR + HMAC-SHA256) para que nadie pueda leerlos ni descifrarlos sin su clave.
- **Icono oficial de Memi en todas las plataformas (adiós icono de Flutter)**:
  - Sustituido el icono predeterminado de Flutter por la cabecita robótica de **Memi** en Android (`.apk` — todos los `mipmap-*`), Windows (`.exe` — `app_icon.ico` multiresolución), Web (`favicon.png` y `Icon-*`), macOS (`AppIcon.appiconset`) e iOS (`AppIcon.appiconset`), además de unificar el logotipo interno `MemorixLogo`.
  - Cada usuario nuevo arranca con la asignatura **Tutorial de Bienvenida** ampliada a **5 temas completos** (explicando Asignaturas, Tarjetas y Baúl, 4 Minijuegos, Aula del Profesor Memo y Creación/Seguridad, cada uno con 6 tarjetas y 8 diálogos) más **4 asignaturas completas** (*Astronomía, Botánica, Informática y Cocina*), con **3 temas × 20 tarjetas** (270 tarjetas iniciales y 17 clases de 8 diálogos totalmente editables).
  - Eliminación de usuario protegida en 2 pasos: validación con su contraseña y segunda confirmación Sí/No advirtiendo de la pérdida total de datos.
- **Gestión completa de tarjetas, temarios y clases**:
  - Nueva pantalla **Gestionar tarjetas** (`TopicCardsManagerScreen`) para revisar, buscar, añadir, editar y eliminar tarjetas individuales.
  - Eliminación de temarios, temáticas y clases de Escuela con **doble confirmación** (`showDoubleConfirmDeleteDialog`).
  - **Bloqueo automático de juegos** en `GamesHubScreen` cuando no existe ningún temario con tarjetas.
- **Icono oficial (`MemorixLogo`) y mascota creativa animada (`Memi`)**:
  - Nuevo logotipo vectorial de Memorix y mascota no-animal **Memi** (cubo-tarjetero holográfico animado con visor LED y 7 estados distintos presentes en cada sección de la app).
- **Nueva experiencia unificada de Asignaturas (Tarjetas + Profesor Memo + Juegos)**:
  - Motor `ProfessorClassroomGame` (`flame`) con **50 animaciones modernas y expresivas** del *Profesor Memo*, incluidas **5 animaciones en equipo junto a Memi en vivo en el aula** (`withMemiWave`, `withMemiExplain`, `withMemiCelebrate`, `withMemiAlert`, `withMemiMagic`) que debutan en el Tutorial cuando el profesor presenta a Memi, más `surfing`, `dj`, `archery`, `hourglass`, `graduation` y las 40 animaciones previas.
  - **Secciones Tarjetas y Escuela unificadas** en una única pestaña **Asignaturas** (4 pestañas inferiores siempre visibles: *Asignaturas*, *Juegos*, *Crear*, *Perfil*) con buscador creativo de asignaturas y **3 bloques creativos por tema**: *Tarjetas de estudio*, *Juegos del tema (`0/4`..`4/4`)* y *Clase del Profesor Memo* (o botón para crearla).
  - **Tarjetas 3D rediseñadas + 4 botones creativos en una sola fila + Baúl de revisión + botón directo a temarios** (`FlashcardTag`: *Difícil*, *Repasar*, *Dominada* y *Baúl*): diseño más limpio dejando solo el icono discreto del dedo en el concepto (sin texto repetitivo), botón **"Volver a temarios · <Asignatura>"** bajo las etiquetas, acceso directo al **Baúl de revisión** dentro del bloque *Tarjetas de estudio* e iconos creativos con insignia de lápiz dorada alineados a la derecha tanto para **gestionar tarjetas** como para **gestionar diálogos** junto a *Ir a clase*.
  - **Menú inferior siempre visible con fondo elegante semitransparente**: el menú inferior nunca desaparece (ni siquiera dentro de Tarjetas, Baúl, Clases o Juegos) y luce una banda superior semitransparente difuminada con efecto cristal (*frosted glass*) para diferenciarlo claramente de la pantalla principal.
  - **Tarjetas de asignatura en tonalidades suaves de colores distintos**: cada asignatura debajo de *"Elige una asignatura"* luce su propia tonalidad pastel degradada única en lugar de fondo blanco.
  - **Cabecera creativa del estudiante (`StudentTopStatusBar`)**: muestra la asignatura actual, el nick del estudiante, la barra de progreso creativa y la medalla destacada del número de nivel en *Asignaturas*, *Tarjetas* y *Juegos*.
  - **Editor más cercano (`Modo Fácil` y `Modo Avanzado`)**: se oculta la jerga técnica en la pestaña avanzada y se añade el botón **"¿Qué es esto? Pregúntale a Memi"** con una explicación breve y en lenguaje cotidiano para usuarios no técnicos.
  - **30 sprites creativos de colores para asignaturas** (`AppIcons.sprites` y `SubjectSpriteIcon`) seleccionables al crear o editar asignaturas para distinguirlas al instante.
  - **Sistema visual de progreso granular** (`TopicProgressBadges` y `LessonStatusBadge`): iconos y colores diferenciados para clases leídas/pendientes, tarjetas repasadas y juegos superados (`0/4` a `4/4`) en toda la app.
  - Escenario interactivo (toca para lanzar chispas/reacción) con pizarra inteligente reactiva y boca sincronizada con el texto.
  - **Contraído por defecto en asignaturas y temarios con vista compacta de categorías activas**: tanto el listado principal de **Asignaturas** como los temarios dentro de cada asignatura arrancan **contraídos por defecto** mostrando de forma limpia el título y los iconos de categorías activas (*Tarjetas*, *Juegos*, *Profesor Memo* y *Baúl*), con botón **"Desplegar todo / Contraer todo"** y flecha individual en cada tarjeta.
  - **Numeración creativa dinámica e independiente por temario**: cada tema muestra una insignia degradada `TEMA 01`, `TEMA 02`... independiente de su nombre (`StudyTopic.displayTitle`), de modo que si borras el temario 1, el temario 2 pasa automáticamente a ser `TEMA 01`.
  - **Botón "Borrar todas" en el gestor de tarjetas (`TopicCardsManagerScreen`)**: al igual que en el gestor de diálogos, ahora puedes vaciar todas las tarjetas de un temario con doble confirmación sin tener que borrar el temario entero.
  - **Nueva pantalla dedicada de gestión de diálogos (`LessonDialoguesManagerScreen`)**: al pulsar el icono de editar diálogos del Profesor Memo en cualquier tema, se abre una vista numerada (`#1`, `#2`, `#3`...) con buscador, selector de las 50 animaciones, pizarra, reordenación, añadir diálogo, eliminar diálogo individual o borrar la clase completa, manteniendo siempre visible el menú inferior.
  - **Estados desactivados con botón de edición colorido**: si un tema aún no tiene tarjetas o no tiene clase del Profesor Memo, su bloque aparece en su misma tonalidad de color suavizada/desactivada pero con el botón de editar resaltado a todo color para incitar a completarlo; y si faltan tarjetas suficientes para jugar (`< 4`), el bloque de Juegos aparece desactivado con el aviso *"Necesitas agregar tarjetas para poder jugar"*.
  - **Cuadrante de diálogo moderno estilo RPG** debajo de la animación con efecto máquina de escribir, flecha animada pulsante para continuar, botón Anterior, atajos de teclado (`Espacio`, `Enter`, `←`, `→`) y acceso directo al finalizar a **"Continuar otra clase"** (siguiente tema con clase del Profesor Memo en la asignatura), Flashcards y Juegos.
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
