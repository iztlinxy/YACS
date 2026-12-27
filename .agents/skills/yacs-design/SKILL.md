---
name: yacs-design
description: "Create, modify or review YACS QML interfaces using its adaptive palette, typography, components and existing panel behavior. Use for visual changes to this repository's YASB desktop."
---

# YACS interface design

Work within the existing desktop and preserve explicit user decisions. The
repository root is three levels above this folder.

## Reference and scope

Read the [design system](../../../docs/design/design-system.md) and the component
being modified. Consult the QML files linked by the guide for current values and
behavior. Screenshots in `docs/previews` illustrate composition and reflect a
particular wallpaper.

This skill guides visual changes in YACS. Project instructions cover Git,
packaging and services without interface changes.

## Apply the design

- Use `Caelestia` roles for surfaces, text, accents, selection and errors. Preserve wallpaper adaptation and light and dark themes.
- Use `UiText`, `Typography`, `MaterialIcon` and `Symbols` with the user's chosen font families. Avoid duplicating glyphs and palette values in views.
- Reuse `ActionTile`, `TrackSlider`, `SettingRow`, `BarPopup`, `SidePanel`, `DockedSurface` and `PopupHover` where appropriate. Inspect neighboring components for radii, margins and density. Guide measurements are references.
- Preserve visible focus, accessible names, keyboard navigation, Escape and focus return. Distinguish selection, hover and pressed states. Banners do not take focus.
- Make loading, empty, error and confirmation states clear. Adapt to available width and long text while keeping the primary action visible.
- Keep views in `modules`, reusable controls in `components` and system queries in `services`. Review bar and GlazeWM configuration when changing frame geometry.

## Verify and document

Validate relevant states and sizes in both themes. Review multiple monitors when
changing anchors. Run the relevant tests in the [development guide](../../../docs/en/development.md).
Visual QML changes require desktop checks when dependencies are available.
Use `yasbc reload` to reload QML in the active installation.

Update affected guides alongside implementation. Update the design system for
shared conventions and report completed checks and pending validation.
