---
name: yacs-design
description: "Crear, modificar o revisar interfaces QML de YACS con su paleta adaptable, tipografía, componentes y comportamiento de paneles existentes. Usar para cambios visuales del escritorio YASB de este repositorio."
---

# Diseño de interfaces YACS

Trabaja sobre el escritorio existente y conserva las decisiones explícitas del
usuario. La raíz del repositorio está tres niveles por encima de esta carpeta.

## Referencia y alcance

Lee el [sistema de diseño](../../../docs/design/design-system.md) y el componente
que se va a modificar. Consulta los archivos QML enlazados por la guía cuando
necesites sus valores o comportamiento actual. Las capturas de `docs/previews`
ilustran la composición; sus colores corresponden a un fondo concreto.

Esta skill orienta cambios visuales en YACS. La configuración de Git, empaquetado
y servicios sin cambios de interfaz se rige por las instrucciones del proyecto.

## Aplicar el diseño

- Usa los roles de `Caelestia` para superficies, texto, acento, selección y errores.
  Conserva la adaptación al fondo y los temas claro y oscuro.
- Usa `UiText`, `Typography`, `MaterialIcon` y `Symbols` respetando las familias
  elegidas por el usuario. Evita duplicar glifos y valores de la paleta en las vistas.
- Reutiliza los controles existentes cuando correspondan: `ActionTile`,
  `TrackSlider`, `SettingRow`, `BarPopup`, `SidePanel`, `DockedSurface` y `PopupHover`.
  Inspecciona el componente vecino para decidir radios, márgenes y densidad;
  las medidas de la guía son referencias, no límites universales.
- Conserva foco visible, nombres accesibles, navegación por teclado, Escape y
  retorno del foco. Distingue selección, hover y pulsación. Los banners no toman foco.
- Mantén carga, vacío, error y confirmación comprensibles. Adapta la composición
  al ancho disponible y al texto largo sin ocultar la acción principal.
- Separa vistas en `modules`, controles reutilizables en `components` y consultas
  del sistema en `services`. Si cambias geometría del marco, revisa también la
  configuración de barras y GlazeWM indicadas en la guía.

## Verificar y documentar

Valida los estados y tamaños relevantes del componente en ambos temas. Revisa
varios monitores si cambias anclajes. Ejecuta las pruebas pertinentes de la
[guía de desarrollo](../../../docs/en/development.md); los cambios visuales QML
requieren las comprobaciones de escritorio cuando sus dependencias estén disponibles.
Para inspección en la instalación activa, `yasbc reload` recarga el QML.

Actualiza las guías afectadas junto con la implementación. Si cambias las
convenciones compartidas, actualiza el sistema de diseño en vez de duplicarlas
como reglas en esta skill. Informa qué se comprobó y cualquier validación pendiente.
