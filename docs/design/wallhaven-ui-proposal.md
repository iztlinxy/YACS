# Propuesta de UI para Wallhaven

Estado: propuesta de diseño. En esta tarea se aplica la resolución con icono en
la esquina inferior izquierda; el rediseño del visor y del recorte queda propuesto.

## Revisión de la interfaz actual

- **Scale & crop:** la vista de resultado mide solo 150 px de alto y no muestra
  qué parte del original queda fuera. Los dos botones finales tienen el mismo
  peso visual y mezclan la elección del formato con la confirmación de descarga.
- **Imagen ampliada:** la cabecera solo muestra la resolución. Los dos botones
  de descarga ocupan todo el ancho; faltan controles de zoom y navegación entre
  las cuatro imágenes. Abrir el recorte desde el visor superpone otro diálogo.
- **Carga y errores:** el visor puede repetir el estado de carga o el error
  en el centro y debajo de la imagen. Un estado único evita duplicaciones y
  mantiene estable el espacio disponible para la imagen.

## Recomendación: visor integrado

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

La propuesta conserva la cuadrícula 2 × 2 sin scroll, los tooltips desactivados
en las miniaturas y los dos accesos de la galería: Descargar y Descargar y aplicar.
Ambos llevan al mismo editor, con Aplicar al terminar preseleccionado según el acceso.

## Alternativa: diálogo compacto

Mantener el visor y el diálogo de descarga separados, pero sustituir el pequeño
resultado por una imagen más grande en la parte superior. Elegir Original o
Ajustar antes de confirmar, agrupar los campos de tamaño y usar una sola acción
principal. Mantener el recorte centrado simplifica la implementación, aunque
ofrece menos control del encuadre y conserva el salto entre diálogos.

## Criterios para implementar el rediseño

- Escape cierra la vista activa y devuelve el foco al wallpaper seleccionado.
- Tab y los controles con nombre permiten completar el flujo con teclado.
- Zoom y desplazamiento afectan a la inspección, nunca a la descarga original.
- Si se permite mover el encuadre, pasar su posición normalizada al cliente C#;
  la máscara de la UI y los píxeles exportados deben coincidir.
- Cancelar no descarga ni aplica; confirmar conserva el identificador capturado.
- Original y copia siguen separados; se mantienen los límites de tamaño actuales.
- Verificar ambos temas, carga, error y tamaños de ventana de 320 a 1000 px.
