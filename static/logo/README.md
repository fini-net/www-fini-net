# FINI logo

The FINI logo lives in this directory. Hugo copies it to `public/logo/`, so the
site serves it from `/logo/`.

## Files

- `fini_logo-editable.svg` is the source. Its FINI and .net text is real text,
  so it only renders correctly with the Futura font installed.
- `fini_logo.svg` is generated from the source by `just logo-svg`. Inkscape
  converts the text to paths, so the font is no longer needed to draw it. Do
  not edit it by hand.
- `fini_logo.png` is a 500x500 export of `fini_logo.svg`, padded with
  transparency to keep it square. It suits a favicon and square profile images.

Both SVG files carry `role="img"` and a `<title>` with the text "FINI.net".
When the logo is used in an `<img>` tag, set its `alt` text as well.

## Regenerating

After editing `fini_logo-editable.svg`, regenerate the SVG:

```bash
just logo-svg
```

To refresh the PNG from the SVG:

```bash
just logo-png
```

## Requirements

- Inkscape
- `xmllint`, which comes with libxml2
- `rsvg-convert` and ImageMagick (`magick`)
- The Futura font

On macOS, install the tools with
`brew install inkscape librsvg imagemagick`. On Debian or Ubuntu, use
`apt install inkscape libxml2-utils librsvg2-bin imagemagick`.

`just logo-svg` stops when it cannot find the Futura font, because Inkscape
would otherwise draw the text with a substitute font without warning.

## Publishing

GitHub Pages deploys the committed `public/` directory, which Hugo fills from
`static/`. After changing any file in this directory, run `just hugo` and
commit the updated files in `public/logo/` as well.
