# Propuesta de UI para Wallhaven

[Diseño](README.md) · [Guía vigente de paneles y ajustes](../en/yasb.md)

Estado: variante **Visor integrado** elegida y aplicada. Una sola ventana reúne
la vista previa y los ajustes de descarga. La resolución con icono permanece en
la esquina inferior izquierda.

## Revisión de la interfaz anterior

- **Scale & crop:** la vista de resultado mide solo 150 px de alto y no muestra
  qué parte del original queda fuera. Los dos botones finales tienen el mismo
  peso visual y mezclan la elección del formato con la confirmación de descarga.
- **Imagen ampliada:** la cabecera solo muestra la resolución. Los dos botones
  de descarga ocupan todo el ancho; faltan controles de zoom y navegación entre
  las cuatro imágenes. Abrir el recorte desde el visor superpone otro diálogo.
- **Carga y errores:** el visor puede repetir el estado de carga o el error
  en el centro y debajo de la imagen. Un estado único evita duplicaciones y
  mantiene estable el espacio disponible para la imagen.

## Variante aplicada: visor integrado

Un único diálogo con dos vistas, **Vista previa** y **Scale & crop**, conserva
la selección y evita superponer ventanas.

| Zona | Vista previa | Scale & crop |
| --- | --- | --- |
| Cabecera | Wallhaven, identificador discreto y cerrar | Misma cabecera y retorno a la vista previa |
| Imagen | Área amplia, imagen completa y zoom Ajustar / 100 % | Original con máscara de descarte, encuadre y cuadrícula |
| Resolución | Icono y dimensiones abajo a la izquierda | Origen y salida identificados en el panel de ajustes |
| Ajustes | Navegación entre las cuatro imágenes y teclado | Original / Ajustar, preset de pantalla y ancho × alto |
| Confirmación | Descargar abre los ajustes | Un botón Descargar y opción Aplicar al terminar |

En ventanas amplias, el editor coloca el lienzo a la izquierda y los ajustes a
la derecha. En ventanas estrechas, coloca primero la imagen y después los
ajustes, sin reducir las acciones a iconos ambiguos.

El recorte puede desplazarse con el ratón o con las flechas y volver al centro.
La resolución de salida y la conservación del original quedan visibles antes
de confirmar. Un único estado de carga con reintento aparece sobre el lienzo,
sin mover el resto de la interfaz.

El visor conserva la cuadrícula 2 × 2 sin scroll, los tooltips desactivados
en las miniaturas y los dos accesos de la galería: Descargar y Descargar y aplicar.
Ambos llevan al mismo editor, con Aplicar al terminar preseleccionado según el acceso.

## Exportación y conservación de archivos

Original guarda el JPG o PNG sin alterarlo. Fit genera una copia PNG con las
dimensiones y la posición del encuadre elegidos. Los campos de tamaño se
desactivan al elegir Original y conservan su valor para volver a Fit.

La posición se pasa al cliente C# normalizada entre 0 y 1, con cuatro decimales.
El cliente aplica esa posición sobre el margen disponible para el recorte.
Cada posición tiene un nombre de archivo distinto, de modo que una copia
centrada no se reutiliza para un encuadre desplazado. El original se conserva.

Download desde Preview cambia a Scale & crop; solo una segunda confirmación
guarda el archivo. Los accesos Download y Download and apply de la galería abren
directamente los ajustes. Apply after download puede cambiarse antes de confirmar.
Back o Escape en los ajustes vuelve a Preview en la misma ventana, conservando
tamaño, encuadre y aplicación. Escape en Preview o cerrar con X vuelve a la galería.

## Verificación del comportamiento

- Escape desde los ajustes vuelve a Preview; cerrar devuelve el foco al wallpaper.
- Tab y los controles con nombre permiten completar el flujo con teclado.
- Zoom y desplazamiento afectan a la inspección, nunca a la descarga original.
- La máscara de la UI y los píxeles exportados usan la misma posición normalizada.
- Cancelar no descarga ni aplica; confirmar conserva el identificador capturado.
- Original y copia siguen separados; se mantienen los límites de tamaño actuales.
- Verificar ambos temas, carga, error y tamaños de ventana de 320 a 1000 px.
