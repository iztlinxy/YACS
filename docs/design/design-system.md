# Sistema de diseño YACS

[Diseño](README.md) · [Paneles y ajustes](../en/yasb.md) · [Skill de diseño](../../.agents/skills/yacs-design/SKILL.md)

Estado: aplicado. Esta referencia describe los componentes y convenciones del
escritorio actual. Los archivos QML enlazados son la fuente de sus valores; al
cambiar un componente compartido, actualizar esta guía junto con su implementación.

## Identidad y fuentes de referencia

YACS usa superficies tonales, formas redondeadas, iconos Material y paneles
conectados al marco del escritorio. La jerarquía se apoya en color, espacio y
tipografía. El [ejemplo de ajustes](../previews/ajustes.png) y el
[dashboard](../previews/dashboard.png) muestran su composición, con datos de ejemplo.
El color de una captura corresponde a ese fondo de pantalla; no fija un color
de marca para todas las vistas.

| Fuente | Responsabilidad |
| --- | --- |
| [Caelestia.qml](../../yasb/settings/Caelestia.qml) | Paletas semánticas clara y oscura, adaptadas al fondo. |
| [Typography.qml](../../yasb/settings/Typography.qml) | Familias elegidas por el usuario y ejes variables. |
| [UiText.qml](../../yasb/settings/UiText.qml) | Texto de interfaz con la tipografía compartida. |
| [MaterialIcon.qml](../../yasb/settings/MaterialIcon.qml) y [Symbols.qml](../../yasb/settings/Symbols.qml) | Representación y catálogo de iconos. |
| [Desktop.qml](../../yasb/settings/Desktop.qml) | Preferencias, atajos y geometría compartida. |

## Color y jerarquía

Usar propiedades de `Caelestia` para que cada estado responda al tema y al fondo.
Los siguientes roles describen la base común; mantener las variaciones que ya
necesite el componente del área que se modifica.

| Rol | Uso |
| --- | --- |
| `frame` | Marco del escritorio. |
| `surface`, `lowest`, `low` | Fondo principal y niveles de superficie. |
| `card`, `high`, `highest` | Tarjetas, controles y realce al pasar el puntero. |
| `text`, `muted` | Texto principal y secundario. |
| `primary`, `primaryInk` | Acento y contenido sobre el acento. |
| `primaryContainer`, `secondaryContainer` | Selección y pulsación en controles como `ActionTile`. |
| `outline`, `divider` | Contornos y separadores. |
| `success`, `error` | Confirmación y error cuando el significado lo requiera. |

Evitar copiar valores hexadecimales de capturas a las vistas. Mantener unidos
fondo y color de contenido para conservar la legibilidad en ambos temas.
La selección, el foco de teclado y el hover son estados distintos.

## Tipografía e iconos

Usar `UiText` para texto de interfaz. `Typography.sans` parte de Google Sans Flex
con `ROND: 25`; `Typography.clock` parte de Rubik y `Typography.mono` de
CaskaydiaCove Nerd Font. Respetar las familias que el usuario haya elegido.
`MaterialIcon` aplica `Typography.icon` y sus ejes; seleccionar el glifo mediante
`Symbols` en lugar de copiar códigos Unicode en cada vista.

En ajustes, `SettingRow` usa 14 px para la etiqueta y 12 px para la descripción;
`ActionTile` usa 13 px para su texto. Son referencias de esos componentes, no una
escala rígida para relojes, títulos o métricas. Conservar ajuste de línea o
elipsis según la función del texto y permitir nombres y descripciones largos.

## Componentes y geometría

| Componente | Cuándo reutilizarlo |
| --- | --- |
| [ActionTile](../../yasb/components/ActionTile.qml) | Botones de acción con selección, peligro, icono y foco. Altura implícita de 44 px y radio máximo de 20 px. |
| [TrackSlider](../../yasb/components/TrackSlider.qml) | Niveles con variante normal o prominente, estado silenciado y foco. |
| [SettingRow](../../yasb/modules/settings/SettingRow.qml) | Preferencia booleana con etiqueta, descripción y control. Altura mínima de 46 px, padding horizontal de 12 px y radio de 14 px. |
| [BarPopup](../../yasb/components/BarPopup.qml) | Ventana emergente vinculada al tema, visibilidad y geometría de su barra. |
| [SidePanel](../../yasb/components/SidePanel.qml) y [DockedSurface](../../yasb/components/DockedSurface.qml) | Panel lateral integrado al marco. La superficie usa una curva de 22 px y solapa el borde 1 px. |
| [PopupHover](../../yasb/components/PopupHover.qml) | Coordinación del puntero entre disparador y panel con los tiempos de `Desktop`. |
| [NoticeCard](../../yasb/modules/controls/NoticeCard.qml) y [NoticeHost](../../yasb/modules/controls/NoticeHost.qml) | Aviso compacto unido al marco superior derecho, con icono circular, título, antigüedad y expansión sin tomar el foco. Usa las superficies y el texto de la paleta activa. |

Seguir los márgenes, espaciados y radios del componente vecino antes de crear
otros. Las medidas anteriores documentan el código actual y se pueden adaptar
cuando el contenido lo exija.
El marco tiene una línea de 8 px; las barras reservan 48 px a la izquierda,
8 px a la derecha y 20 px arriba y abajo. Cualquier cambio de esa geometría
requiere revisar [YASB](../../yasb/config.yaml),
[FrameCorners](../../yasb/components/frame/FrameCorners.qml) y
[GlazeWM](../../glazewm/config.yaml) conjuntamente.

## Interacción y composición

- Reutilizar controles con foco y semántica accesible. Los botones de solo icono
  necesitan nombre accesible; comprobar activación por teclado y foco visible.
- Conservar Escape, retorno de foco, apertura por atajo y transferencia del
  puntero al panel. Los banners de notificación no deben tomar el foco del usuario.
- Dar estados claros de carga, vacío y error, y confirmar las operaciones cuando
  el servicio haya informado el resultado. Usar movimiento breve con propósito;
  `ActionTile` cambia el color en 100 ms, sin imponer ese tiempo a todas las vistas.
- Adaptar la composición al espacio disponible. El
  [visor integrado de Wallhaven](wallhaven-ui-proposal.md) es una referencia para
  colocar ajustes al lado o debajo de una imagen conservando la misma operación.
- Mantener composición visual en `modules`, controles compartidos en `components`
  y consultas del sistema en `services`. Añadir preferencias a `Desktop` cuando
  corresponda, sin sustituir la configuración privada de la instalación activa.

## Validación de cambios visuales

Revisar ambos temas, foco y teclado, texto largo, estados de carga/error y el
ancho mínimo del panel modificado. Para el visor de Wallhaven, conservar su
cobertura de 320 a 1000 px. Revisar varios monitores cuando se cambien anclajes
o geometría del marco.

Ejecutar `python -B tests/test_desktop.py -v` si Python, PySide6, PyYAML y los
módulos QML de YASB están disponibles, además de
`./tests/test_documentation.ps1` al cambiar esta guía. Ejecutar las pruebas del
servicio afectado si cambia su comportamiento. Para inspección visual de QML,
usar `yasbc reload` y comparar el resultado con el alcance solicitado; informar
qué pudo comprobarse y qué quedó pendiente. La
[guía de desarrollo](../en/development.md) detalla los requisitos.
