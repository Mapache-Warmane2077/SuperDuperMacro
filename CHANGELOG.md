# Super Duper Macro · Historial de cambios

**Español** · [English](CHANGELOG_EN.md) · [Guía del addon](README.md) · [Descargar 2.0.0](https://github.com/Mapache-Warmane2077/SuperDuperMacro/releases/download/v2.0.0/SuperDuperMacro_2.0.0.zip)

## 2.0.0 · 22 de diciembre de 2026

**Wrath of the Lich King 3.3.5a** · Compilación 12340 · Interfaz 30300

Si vienes de 1.9, puedes conservar tus macros y carpetas. La versión 2.0 mantiene el formato de los datos guardados. Antes de actualizar, guarda una copia de `WTF` y sustituye la carpeta `SuperDuperMacro` por la del ZIP.

### Comparar versiones

Esta es la primera versión estable de este repositorio. RC4, RC5 y RC6 fueron versiones de prueba. Reconstruimos la secuencia de cambios del addon a partir de los archivos originales y cotejamos las cuatro etapas con sus ZIP. Los enlaces abren el código de cada cambio.

| Comparación | Cambios | Archivos | Líneas añadidas | Líneas eliminadas |
| --- | ---: | ---: | ---: | ---: |
| [1.9.0 RC4 → 2.0.0](https://github.com/Mapache-Warmane2077/SuperDuperMacro/compare/a82e5f2e65b99edac96759635e92dd14c003c99f...aad55fda5a0a434d035a16fb85c482a8b54eab80) | 16 | 17 | +1193 | −193 |
| [1.9.0 RC4 → 1.9.0 RC5](https://github.com/Mapache-Warmane2077/SuperDuperMacro/compare/a82e5f2e65b99edac96759635e92dd14c003c99f...4de1bdfd407643cadcebf4145e4d35e592dbdff0) | 9 | 15 | +376 | −103 |
| [1.9.0 RC5 → 2.0.0 RC6](https://github.com/Mapache-Warmane2077/SuperDuperMacro/compare/4de1bdfd407643cadcebf4145e4d35e592dbdff0...26ebd08ebcac6346f50cc6099b8f831f6dcbb21e) | 6 | 16 | +850 | −122 |
| [2.0.0 RC6 → 2.0.0](https://github.com/Mapache-Warmane2077/SuperDuperMacro/compare/26ebd08ebcac6346f50cc6099b8f831f6dcbb21e...aad55fda5a0a434d035a16fb85c482a8b54eab80) | 1 | 4 | +11 | −12 |

Cada fila compara sus dos extremos. Una misma línea puede cambiar en varias etapas, por eso los recuentos parciales no se suman.

### 2.0.0 · Publicación estable

- **Publicar la versión estable 2.0.0.** Se retiró la marca RC6 de las comprobaciones, la información del addon y los informes. El manifiesto identifica la versión estable y se actualizaron las instrucciones incluidas. Los 19 archivos del addon coinciden con el ZIP publicado. [`aad55fd`](https://github.com/Mapache-Warmane2077/SuperDuperMacro/commit/aad55fda5a0a434d035a16fb85c482a8b54eab80)

**Qué instalar.** El ZIP funciona por sí solo. Los scripts como la [alerta de vida](README.md#custom-lua) son ejemplos que puedes añadir tú mismo. No se ejecutan al instalar el addon.

### 2.0.0 RC6 · Editor, idiomas y actualización

- **Separar el tamaño total del límite por línea.** Una macro de 4794 bytes cuya línea más larga ocupa 744 todavía tiene 279 bytes libres en esa línea. Con 1024 bytes en una línea se desactiva **Guardar** y se conserva el borrador. Un error de sintaxis Lua también bloquea el guardado hasta la próxima edición, sin recompilar en cada pulsación. [`ee3cd4b`](https://github.com/Mapache-Warmane2077/SuperDuperMacro/commit/ee3cd4bd5d4ac692cd7e1ee33eb8e415e5f87eda)
- **Ajustar filtros, fuentes y contraste.** Se midió el espacio de las etiquetas y la flecha del filtro de personaje para evitar recortes como los observados con ElvUI. La cabecera y el contador se adaptan a la fuente. La selección tiene un fondo más oscuro. [`328d9af`](https://github.com/Mapache-Warmane2077/SuperDuperMacro/commit/328d9afee8134d5bd7693cf3d7827b3e38548367)
- **Completar 420 traducciones pendientes.** Se completaron 60 textos por cada uno de los siete idiomas pendientes. Los nombres de comandos y el contenido de las macros se conservan tal como están. [`b2d59e4`](https://github.com/Mapache-Warmane2077/SuperDuperMacro/commit/b2d59e402ad37bc25eefbbe3b87a8f51e66dcea5)
- **Traducir el contador y el informe de diagnóstico.** El contador y el informe incorporaron 28 textos por idioma. Los nueve diccionarios tienen 164 entradas cada uno. El cliente esMX usa esES y enGB usa enUS. Los códigos técnicos siguen siendo identificables. [`b409a85`](https://github.com/Mapache-Warmane2077/SuperDuperMacro/commit/b409a851227500088ebb4cc0aa1148703ec0341f)
- **Preparar la candidata 2.0.0 RC6.** Se actualizaron los identificadores de versión sin cambiar los nombres de las variables guardadas. La prueba de migración conservó carpetas, scripts, nombres de botones y el ámbito de personaje. [`c87eca8`](https://github.com/Mapache-Warmane2077/SuperDuperMacro/commit/c87eca83180d6834b5468a065491aebcd931d823)
- **Aclarar el uso de Custom Lua y los límites del editor.** La guía explica la ejecución por nombre y la vista previa de hasta 600 líneas u 80 000 bytes. Ese límite solo afecta a la vista previa. El borrador no se recorta. [`26ebd08`](https://github.com/Mapache-Warmane2077/SuperDuperMacro/commit/26ebd08ebcac6346f50cc6099b8f831f6dcbb21e)

### 1.9.0 RC5 · Correcciones y recuperación

- **Recuperar carpetas y proteger las macros del juego.** Si falta el índice raíz, se mantienen las carpetas válidas. Las entradas sin identificador o con uno repetido reciben uno libre. Se comprueba el contenido tras escribir y antes de borrar. Una cabecera idéntica ya no basta para eliminar una copia al iniciar sesión. Si los datos están dañados, revisa la organización tras recuperarlos. [`6e3b883`](https://github.com/Mapache-Warmane2077/SuperDuperMacro/commit/6e3b883f84cbda9b2c7d2014390279846d159480)
- **Corregir los avisos al salir de combate.** Un cambio en cola podía anunciarse como aplicado aunque el juego rechazara la escritura. Ahora se comprueba el resultado y se siguen procesando las demás tareas. Una macro guardada en SDM aún puede quedar pendiente si faltan ranuras o hay un conflicto. [`1ac5e88`](https://github.com/Mapache-Warmane2077/SuperDuperMacro/commit/1ac5e886e0488ccedeb34ac31b1aeaa53313abe5)
- **Corregir iconos y tiempos de reutilización de objetos.** En `/castsequence`, un objeto con un hechizo asociado podía mostrar el icono equivocado. Ahora tiene prioridad el objeto. También se convierten a números las bolsas y ranuras recibidas como texto, incluida la mochila 0. [`5d3d229`](https://github.com/Mapache-Warmane2077/SuperDuperMacro/commit/5d3d229b73340bfe18353856b3c43b360948fd6f)
- **Evitar errores duplicados o atribuidos al addon por equivocación.** El capturador podía confundirse a sí mismo con el origen de un fallo de otro addon. Ahora identifica el primer origen reconocible y evita que el manejador anterior vuelva a registrar el mismo error. [`9d58c01`](https://github.com/Mapache-Warmane2077/SuperDuperMacro/commit/9d58c0199f6e727b5157cae05619ba5e9273d5a7)
- **Mejorar títulos, resaltado y mensajes del editor.** Se reserva espacio según la altura del título. La vista previa reconoce más comentarios y condiciones de directivas sin modificar el texto. El validador indica la línea exacta de un carácter nulo con distintos tipos de salto de línea. [`506f8a5`](https://github.com/Mapache-Warmane2077/SuperDuperMacro/commit/506f8a5a292e11eb5e6e62179fc75e810fb1c431)
- **Traducir los motivos de rechazo al recibir macros.** Los motivos de rechazo de transferencias se muestran en español. Se añadieron 18 textos a cada uno de los siete idiomas que tenían traducciones parciales. [`9d1c377`](https://github.com/Mapache-Warmane2077/SuperDuperMacro/commit/9d1c377406c9cb41cfa21ad9e1998b713889bd9a)
- **Dejar inactivas las macros de prueba interrumpidas.** Las entradas temporales se marcan antes de incorporarlas. Si se interrumpe una prueba, al entrar de nuevo en el mundo el addon omite su activación hasta que se revisen. [`94c1d88`](https://github.com/Mapache-Warmane2077/SuperDuperMacro/commit/94c1d8874fa20c1e7b84727c7f58638153dc6e17)
- **Identificar la candidata 1.9.0 RC5.** Se actualizaron la identificación del paquete, la información de versión y el diagnóstico para distinguir esta compilación de RC4. [`2b15830`](https://github.com/Mapache-Warmane2077/SuperDuperMacro/commit/2b158308ca7ea55b2210972604e2cfb9c3e57e5c)
- **Documentar instalación y recuperación para RC5.** Se revisaron las instrucciones de actualización, las copias de seguridad y los límites de las pruebas. Se conservó la documentación histórica del autor original. [`4de1bdf`](https://github.com/Mapache-Warmane2077/SuperDuperMacro/commit/4de1bdfd407643cadcebf4145e4d35e592dbdff0)

### 1.9.0 RC4 · Punto de partida

- **Partir de Super Duper Macro 1.9.0 RC4.** Ya incluía carpetas, macros de botón y flotantes, scripts por nombre, vista previa y diagnóstico local. Inglés y español tenían 130 textos por idioma. Otros siete idiomas tenían 58 cada uno. [`a82e5f2`](https://github.com/Mapache-Warmane2077/SuperDuperMacro/commit/a82e5f2e65b99edac96759635e92dd14c003c99f)

### Herramientas de prueba y diagnóstico

Estas mejoras se hicieron durante el desarrollo. DevTools se mantiene aparte del ZIP para jugadores.

- **Recuperación.** DevTools registra los datos de cada prueba antes de crear entradas temporales. Antes de limpiarlas comprueba su identidad, contenido y ranura. Conserva las entradas ambiguas y permite recuperar pruebas interrumpidas de versiones anteriores.
- **Combate.** La captura pasó a observar la actividad sin añadir operaciones a la cola. Registra interrupciones y distingue una restauración del tiempo de reutilización de una escritura duplicada. Cuenta los eventos por botón incluso después de los primeros 1000 detalles. Si falta información, indica que la comprobación no fue concluyente.
- **Informes.** El lector local separa versiones, grupos e idiomas y analiza datos sin ejecutar el archivo recibido. El registro filtra rutas y errores ajenos. Los resultados de pruebas manuales se mantienen separados.
- **Validación.** Las pruebas cargan los archivos en el orden del manifiesto y compilan los controladores del XML. Se verifican los caracteres UTF-8, el guardado y descarte, las traducciones, las actualizaciones y el contenido de los ZIP tras extraerlos en limpio.

### Qué se ha probado

- **2.0.0 estable.** El paquete público pasó 79 pruebas en Lua 5.1 y otras 79 en Lua 5.3 con la API de WoW simulada. Se comprobaron 15 archivos Lua y 89 controladores XML. Se verificó que la descarga pública coincide byte por byte con el paquete original.
- **2.0.0 RC6.** Las pruebas conjuntas con DevTools dieron 97 resultados correctos por intérprete. En la prueba integrada se omitieron dos mediciones que requieren las fuentes y coordenadas reales del juego.
- **1.9.0 RC5.** Dentro de WoW se completaron 49 de 49 pruebas con la interfaz original y otras 49 de 49 con ElvUI y AddOnSkins. Esos resultados corresponden a RC5. Queda pendiente verificar la presentación de la versión estable en el cliente.

Para informar de un problema, copia el texto de `/sdm report`. No compartas el archivo de variables guardadas, que incluye tus macros y scripts.

[Historial original hasta 1.8.3](SuperDuperMacro/sdm%20Readme.txt) · [Notas de 2.0.0](https://github.com/Mapache-Warmane2077/SuperDuperMacro/releases/tag/v2.0.0) · [Código de 2.0.0](https://github.com/Mapache-Warmane2077/SuperDuperMacro/tree/v2.0.0/SuperDuperMacro)

**hypehuman** creó el addon original. [El Mapache Warmane](https://github.com/Mapache-Warmane2077) mantiene la versión para WotLK.
