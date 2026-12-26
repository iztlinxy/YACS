# Preferencias del usuario

- Crea siempre un commit de los cambios solicitados por el usuario al terminar cada tarea, después de las verificaciones correspondientes.

# Organización y documentación

- Sigue la [organización aplicada](docs/es/organizacion.md) y el [índice de documentación](docs/README.md).
- Conserva las rutas de ejecución `yasb`, `glazewm` y `Scripts`; comprueba sus referencias antes de cualquier traslado.
- Actualiza las guías y los índices junto con el cambio que documentan. Las propuestas aplicadas deben enlazar la guía vigente.
- Ejecuta `./tests/test_documentation.ps1` cuando cambien documentación o rutas del proyecto, además de las pruebas pertinentes al cambio.

# Diseño de interfaces

- Para crear o modificar interfaces QML de YACS, usa la [skill yacs-design](.agents/skills/yacs-design/SKILL.md).
- La referencia vigente es el [sistema de diseño](docs/design/design-system.md); reutiliza la paleta, tipografía y componentes del proyecto según el área modificada.
