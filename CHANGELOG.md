## [Unreleased]

- Add `hover` and `hovered_wait_for` to hover over an element, such as a chart showing a tooltip, before a shot is taken
- Add `scroll_to` and `scroll_by` to scroll the page to an element or by a number of pixels, and `frame`, `frame_scroll_to`, and `frame_scroll_by` to do the same inside an iframe, before a shot is taken
- Add `clicked_wait_for` to wait for what a `click` reveals
- Add `max_height` to clips to keep only the top of a tall element
- Add `scale` and `format` (`png` or `webp`) defaults, which a shot can override along with `viewport`, `quality`, and `output_dir`
- Add `steps` to click and focus elements, press key combinations, type into fields, and wait for selectors in order before a shot is taken
- Add `dismiss` to close a banner, such as a cookie consent banner, after each browser opens

## [0.3.0] - 2026-11-30

- Add `images` for logos, watermarks, and other artwork Proofsheet did not capture, read from a local path, downloaded from a URL, or downloaded from an `<img>` selected on any webpage
- Draw them in compositions with `image:` layers, which take the same crop, resize, radius, rotation, and shadow options as `shot:` layers

## [0.2.0] - 2026-09-19

- Add the `compose` command for arranging captured screenshots on solid, transparent, gradient, or image backgrounds
- Add per-layer cropping, proportional resizing, rounded corners, rotation, and shadows

## [0.1.0] - 2026-09-09

- Initial release
