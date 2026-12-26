# Organización del proyecto y limpieza segura

Estado: propuesta de organización documentada. Se mantienen las rutas del código
actual; este cambio añade el índice y la plantilla sin trasladar archivos de ejecución.

## Objetivo

Separar configuración del escritorio, herramientas de desarrollo, documentación
y archivos generados. La copia de trabajo puede ser también la instalación activa
de YASB, por lo que un archivo ignorado por Git no implica que se pueda borrar.

## Estructura recomendada

```text
YACS/
├── .github/workflows/       Automatización de GitHub
├── yasb/                    Configuración y código que carga YASB
│   ├── config.yaml          Registro de barras y widgets
│   ├── components/          Controles visuales reutilizables
│   ├── layouts/             Composición de barras
│   ├── modules/             Funciones agrupadas por área
│   ├── services/            Servicios QML y auxiliares C#/PowerShell
│   ├── settings/            Estado compartido, tipografía y preferencias
│   ├── themes/              Tema
│   ├── widgets/             Puntos de entrada registrados
│   └── fonts/               Fuentes y sus licencias
├── glazewm/                 Configuración del gestor de ventanas
├── Scripts/                 Configuración, compilación, mediciones y releases
├── tests/                   Pruebas y fixtures
├── docs/
│   ├── README.md            Índice de documentación
│   ├── en/                  Guías actuales en inglés
│   ├── es/                  Guías en español
│   ├── design/              Propuestas y decisiones con estado explícito
│   ├── benchmarks/          Informes y datos de medición reproducibles
│   ├── releases/            Notas por versión
│   ├── previews/            Capturas publicadas y enlazadas
│   ├── licenses/            Avisos y licencias
│   └── templates/           Plantillas de documentación
├── README.md                Presentación e inicio rápido
├── AGENTS.md                Instrucciones para agentes
├── LICENSE
└── version.json             Versión de la distribución
```

La estructura aprovecha las carpetas que ya existen. `yasb`, `glazewm` y `Scripts`
conservan nombre y ubicación porque hay variables de entorno, importaciones QML,
scripts, pruebas y paquetes publicados que dependen de esas rutas.
No se propone introducir una carpeta `src/` en esta etapa.

Los módulos se agrupan por función, como `modules/controls` o `modules/settings`.
Cada servicio mantiene juntos su QML y sus auxiliares. Los widgets son puntos de
entrada; los controles compartidos pertenecen a `components/`.
Los scripts mantienen los prefijos existentes `Build-`, `Get-`, `Set-`, `Measure-`
y `Update-`. Una subdivisión futura de `Scripts/` requiere adaptar y comprobar sus
rutas en pruebas, documentación, empaquetado y actualizaciones.

## Archivos locales y generados

| Ubicación | Política |
| --- | --- |
| `yasb/.env` | Configuración privada; conservarla cuando la use el escritorio. No publicarla. |
| `yasb/services/updates/UpdaterHost.exe` | Auxiliar generado necesario para actualizar desde ajustes. |
| `yasb/services/wallhaven/WallhavenClient.exe` | Auxiliar generado necesario para buscar y descargar fondos. |
| `yasb/services/wallpapers/Read-WallpaperPalette.exe` | Auxiliar generado necesario para extraer la paleta del fondo. |
| `yasb/yasb.log` | Log activo; dejar que YASB gestione su escritura y rotación. |
| `%LOCALAPPDATA%/YASB/data/IztliDots/` | Preferencias, cachés y estado del usuario fuera del repositorio. No forma parte de la limpieza del proyecto. |
| `dist/` | Salida temporal de compilación y distribución; se puede regenerar. |
| `.local/` | Espacio opcional e ignorado para experimentos; revisar antes de borrar. No guardar aquí dependencias de ejecución. |
| `.venv/` | Entorno opcional y regenerable de pruebas. Nunca se publica. |
| `.vscode/`, `.qmlls.ini`, `.qmllint.ini`, `__pycache__/` | Configuración local del editor y cachés regenerables. |

Los tres ejecutables se generan con `Scripts/Build-Updater.ps1`,
`Scripts/Build-Wallhaven.ps1` y `Scripts/Build-WallpaperPalette.ps1`.
Se conservan junto a sus servicios porque el QML los localiza mediante rutas
relativas. El empaquetado también los incluye aunque Git los ignore.

## Procedimiento de limpieza

Desde la raíz, inspeccionar primero:

```powershell
git fetch origin
git status --short --branch
git log --oneline origin/main..HEAD
git clean -ndx
[Environment]::GetEnvironmentVariable('YASB_CONFIG_HOME', 'User')
[Environment]::GetEnvironmentVariable('GLAZEWM_CONFIG_PATH', 'User')
```

`git clean -ndx` solo muestra candidatos. No ejecutar su variante de borrado
masivo en una instalación activa: también eliminaría el `.env` y los auxiliares.
Comparar con GitHub no implica descartar commits locales pendientes de publicar.

1. Identificar la instalación activa y las referencias a archivos locales.
2. Seleccionar explícitamente restos regenerables o retirados. Antes de borrar
   carpetas, comprobar su ruta absoluta, que no contengan archivos versionados
   y que no sean enlaces o uniones hacia otra ubicación.
3. Conservar configuración privada, ejecutables de servicio y log activo.
   No vaciar archivos que estén abiertos por el escritorio.
4. Eliminar únicamente los candidatos revisados. Los directorios vacíos de
   funciones retiradas se pueden quitar si ya no tienen referencias.
5. Verificar que los archivos de ejecución conservados no hayan cambiado, que
   YASB siga activo y que las pruebas pertinentes pasen. Registrar cualquier
   prueba que no se pueda ejecutar y su motivo.
6. Revisar `git diff --check`, actualizar documentación y crear el commit.
   Los borrados de archivos ignorados liberan espacio, pero no aparecen en Git.

## Sistema de documentación

El [índice](../README.md) asigna un lugar a cada tipo de documento y establece
cuándo actualizarlo. La [plantilla](../templates/document.md) sirve como punto de
partida para una guía o propuesta; adaptar los apartados a su propósito.

- **Uso:** instrucciones actuales para instalar, configurar y operar el escritorio.
- **Desarrollo:** arquitectura, pruebas, compilación y publicación.
- **Diseño:** problema, alternativas, decisión, estado y validación. Una propuesta
  aplicada enlaza la documentación vigente; no sustituye a la guía de uso.
- **Mediciones:** método, entorno, muestras, resultados y límites.
- **Releases:** cambios visibles, compatibilidad y migración por versión.

El código y las guías vigentes cambian en el mismo commit. Las decisiones conservan
su contexto histórico con estado explícito. Las tareas se siguen en GitHub Issues;
las capturas de experimentos y los logs permanecen fuera de la documentación publicada.
