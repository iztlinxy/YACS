# Organization and documentation

- Follow the [current organization guide](docs/en/organization.md) and the [documentation index](docs/README.md).
- Preserve the runtime paths `yasb`, `glazewm` and `Scripts`. Check references before moving them.
- Update guides and indexes alongside the changes they document. Applied proposals must link to the current guide.
- Run `./tests/test_documentation.ps1` when documentation or project paths change, along with the relevant tests.

# Interface design

- Use the [yacs-design skill](.agents/skills/yacs-design/SKILL.md) to create or modify YACS QML interfaces.
- Follow the [design system](docs/design/design-system.md) and reuse the project palette, typography and components for the area being changed.
