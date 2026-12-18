# reprextemplates 0.2.15
* Add `render_svg_assets()` to generate PNG, WebP, JPEG and TIFF 
  assets from SVG files recursively.

# reprextemplates 0.2.14
* Add `create_illustration_catalogue()` to generate recursive 
  illustration catalogues in Quarto with SVG previews.

# reprextemplates 0.2.13
* Add `contact_thunderbird_messages()`, `parse_thunderbird_email()` and 
  `decode_mime_header()`.

# reprextemplates 0.2.12
* Add extensions to fscontext to work with exiftools.

# reprextemplates 0.2.1
* Add media and text layout for Quarto with `media_table()` supported by the 
  vignette *Media Tables*.

# reprextemplates 0.2.0

* Add review bundle workflow with `concat_ordered_text_files()`,
  `concat_files_profile()`, and `create_review_bundles()`.
* Improve package review and forensic inspection workflows through
  profile-based file selection and ordered concatenation.
* Clarify documentation hierarchy between `concat_text_files()`,
  `concat_ordered_text_files()`, and `create_review_bundles()`.

# reprextemplates 0.1.19

* Add `concat_ordered_text_files()` to create ordered review bundles from 
  package files and directories.
* Add `concat_files_profile()` to provide reusable file selection profiles for
  review bundle generation.
* Add package review bundle fixtures under `tests/testthat/testdata` for 
  integration testing.
* Improve integration tests for package review bundle creation and idempotency.

# reprextemplates 0.1.17

* New function `concat_yml_text_files()` to concat only files mentioned in a (
  Quarto-tyle) _yml file.


# reprextemplates 0.1.16

* Improve `concat_text_files()`.
* Small bug fixes in palette creation.
* `rename_ppt_slides()` added back to the package in a more robust version.
