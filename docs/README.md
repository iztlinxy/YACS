# Documentación de YACS

Este índice reúne la documentación del proyecto. El [README principal](../README.md)
es el punto de entrada para instalar y usar el escritorio.

[Guías en inglés](en/README.md) · [Guías en español](es/README.md)

## Guías y referencia

| Documento | Contenido | Cuándo actualizarlo |
| --- | --- | --- |
| [Instalación y retirada](en/installation.md) · inglés | Requisitos, instalación, actualizaciones y recuperación. | Cambien requisitos, rutas o el proceso de instalación. |
| [Paneles y ajustes](en/yasb.md) · inglés | Funciones, preferencias y arquitectura QML. | Cambien widgets, servicios o ajustes visibles. |
| [Ventanas y atajos](en/glazewm.md) · inglés | Reglas, espacios de trabajo y combinaciones de teclas. | Cambien GlazeWM o los atajos compartidos. |
| [Desarrollo y releases](en/development.md) · inglés | Pruebas, compilación, mediciones y publicación. | Cambien scripts, pruebas o distribución. |
| [Organización del proyecto](es/organizacion.md) · español | Estructura aplicada, limpieza segura y reglas de documentación. | Cambien responsabilidades, carpetas o convenciones. |

## Diseño, mediciones y distribución

| Carpeta | Uso |
| --- | --- |
| [design](design/README.md) | Propuestas y decisiones de diseño. Indicar si están propuestas, aceptadas, aplicadas o sustituidas. |
| [benchmarks](benchmarks/README.md) | Informes de rendimiento y sus muestras JSON. Cada informe explica método, entorno y límites. |
| [releases](releases/README.md) | Notas por versión con nombre `v<versión>.md`, usadas por la publicación. |
| [previews](previews/README.md) | Capturas vigentes enlazadas desde documentación. Los experimentos y capturas descartadas son temporales. |
| [licenses](licenses/notices.md) | Atribuciones, licencias y avisos de terceros. |
| [templates](templates/README.md) | Plantilla e instrucciones para nuevas guías y propuestas. |

## Reglas de mantenimiento

1. Buscar primero un documento existente y ampliarlo si ya cubre el tema.
2. Usar `en/` para las guías actuales en inglés y `es/` para guías en español.
   Cada página indica su alcance; una traducción enlaza la versión de referencia.
   Diseño, mediciones y releases se agrupan por tema y pueden indicar su idioma en el índice.
3. Actualizar documentación junto al cambio de comportamiento, en el mismo commit.
   Registrar tareas pendientes en GitHub Issues; las guías describen el estado vigente.
4. Usar enlaces relativos y nombres descriptivos en minúsculas con guiones.
   Incluir comandos que se puedan copiar desde la raíz e indicar sus requisitos.
5. Registrar validación y límites en propuestas y mediciones. Al completar una
   propuesta, actualizar su estado y enlazar la guía que describe el resultado.
6. Enlazar nuevas páginas desde este índice o desde su guía temática y comprobar
   que sus rutas locales existen. No guardar secretos, logs ni dependencias aquí.

Antes del commit, ejecutar `./tests/test_documentation.ps1` desde la raíz.
La prueba comprueba estructura, destinos locales y páginas sin enlace desde este
índice. No requiere Python ni altera YASB. Ver los
[detalles de la comprobación](es/organizacion.md#comprobar-la-organización).
El [workflow de documentación](../.github/workflows/documentation.yml) ejecuta
la misma comprobación en pushes y pull requests que afecten estas rutas.
