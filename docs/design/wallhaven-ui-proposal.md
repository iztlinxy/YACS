# Wallhaven UI proposal

[Design](README.md) · [Current panels and settings guide](../en/yasb.md)

Status: **Integrated viewer** selected and applied. One window combines preview
and download settings. The resolution and icon remain in the lower-left corner.

## Review of the previous interface

- **Scale & crop:** the result preview was only 150 px high and did not show which part of the original would be excluded. The two final buttons had equal visual weight and mixed format selection with download confirmation.
- **Enlarged image:** the header showed only resolution. Two download buttons filled the width, with no zoom or navigation between the four images. Opening crop from the viewer overlaid another dialog.
- **Loading and errors:** the viewer could repeat loading or error states in the center and below the image. A single state avoids duplication and keeps image space stable.

## Applied variant: integrated viewer

One dialog with **Preview** and **Scale & crop** preserves selection and avoids
overlapping windows.

| Area | Preview | Scale & crop |
| --- | --- | --- |
| Header | Wallhaven, subtle identifier and close | Same header and return to preview |
| Image | Large area, full image and Fit / 100% zoom | Original with exclusion mask, crop and grid |
| Resolution | Icon and dimensions at lower left | Source and output identified in settings |
| Settings | Navigation between four images and keyboard controls | Original / Fit, screen preset and width × height |
| Confirmation | Download opens settings | One Download button and Apply after download option |

In wide windows the editor places the canvas on the left and settings on the
right. In narrow windows the image comes first, followed by settings, with
explicit actions.

Move the crop with the mouse or arrow keys and reset it to center. Output
resolution and original preservation remain visible before confirmation. A single
loading state with retry appears over the canvas without shifting the rest of
the interface.

The viewer preserves the fixed 2 × 2 grid, disabled thumbnail tooltips and two
gallery actions, Download and Download and apply. Both open the same editor,
with Apply after download preselected according to the action.

## Export and file preservation

Original saves the unmodified JPG or PNG. Fit generates a PNG copy with the
chosen dimensions and crop position. Size fields are disabled in Original mode
and retain their values when returning to Fit.

The position is passed to the C# client normalized between 0 and 1 with four
decimal places. The client applies it to the available crop margin. Each position
has a distinct filename so a centered copy is not reused for an offset crop.
The original is preserved.

Download from Preview switches to Scale & crop; only a second confirmation saves
the file. Gallery Download and Download and apply open settings directly.
Apply after download can be changed before confirmation. Back or Escape in
settings returns to Preview in the same window, preserving size, crop and apply
choices. Escape in Preview or closing with X returns to the gallery.

## Behavior verification

- Escape from settings returns to Preview; closing returns focus to the wallpaper.
- Tab and named controls allow keyboard completion.
- Zoom and panning affect inspection only, preserving the original download.
- The UI mask and exported pixels use the same normalized position.
- Cancel does not download or apply; confirmation preserves the captured identifier.
- Original and copy remain separate, with current size limits preserved.
- Verify both themes, loading, errors and window sizes from 320 to 1000 px.
