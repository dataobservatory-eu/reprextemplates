#' Create a Recursive Illustration Catalogue
#'
#' Generate a Quarto document containing illustrations discovered
#' recursively in selected directories. The directory hierarchy is
#' represented by Markdown section headings, and each illustration
#' is accompanied by its original filename and relative file path.
#'
#' @param rel_path Character scalar. The starting directory from which
#'   illustration folders are located and in which the generated Quarto
#'   document is written. Defaults to the current working directory.
#' @param folders Character vector. Directory paths relative to
#'   \code{rel_path} to be included in the catalogue. Defaults to
#'   \code{c("png", "jpg", "images")}.
#' @param file_mask Character scalar. A regular expression used to
#'   select illustration filenames. Matching is case-insensitive.
#'   By default, PNG, JPEG and SVG files are included.
#' @param filename_stem Character scalar. The output filename without
#'   the \code{.qmd} extension.
#' @param title Character scalar. The title of the Quarto document.
#' @param subtitle Character scalar. The subtitle of the Quarto document.
#' @param image_width Character scalar. The width of illustrations in
#'   the generated document, expressed as a Quarto-compatible dimension,
#'   such as \code{"90\%"} or \code{"12cm"}.
#' @param svg_width Integer scalar. The width in pixels of PNG previews
#'   generated from SVG illustrations. Defaults to 1800 pixels.
#'
#' @details
#' The function recursively traverses the selected directories and
#' represents their hierarchy using Markdown headings. Page breaks
#' are inserted before first- and second-level headings using the
#' Quarto page-break shortcode.
#'
#' Illustrations are ordered alphabetically within each directory.
#' The generated document contains both HTML and PDF output
#' configurations, with a table of contents and unnumbered sections.
#' HTML output is configured to embed its resources.
#'
#' SVG illustrations are converted to PNG previews using the
#' \pkg{rsvg} package to facilitate PDF rendering. The previews
#' are stored alongside their original SVG files with the suffix
#' \code{_preview.png}. Existing previews are reused unless their
#' corresponding SVG files have been modified.
#'
#' Files ending in \code{_preview.png} are excluded from the
#' illustration inventory to avoid duplicate entries.
#'
#' Missing directories generate warnings. The original working
#' directory is restored when the function exits.
#'
#' The function generates a Quarto source document but does not
#' render it. Rendering can be performed separately using Quarto.
#'
#' @return Invisibly returns the absolute path to the generated
#'   Quarto document as a character scalar.
#'
#' @seealso \code{\link[base]{list.files}},
#'   \code{\link[base]{list.dirs}}
#'
#' @family Quarto utilities
#'
#' @examples
#' fixture_path <- system.file(
#'   "testdata", "media-table",
#'   package = "reprextemplates"
#' )
#'
#' if (nzchar(fixture_path)) {
#'   example_path <- tempfile(
#'     pattern = "illustration-catalogue-",
#'     tmpdir = tempdir()
#'   )
#'   dir.create(example_path)
#'
#'   file.copy(
#'     from = fixture_path,
#'     to = example_path,
#'     recursive = TRUE
#'   )
#'
#'   catalogue <- create_illustration_catalogue(
#'     rel_path = example_path,
#'     folders = "media-table",
#'     file_mask = "\\.(jpg|jpeg)$",
#'     filename_stem = "example_catalogue"
#'   )
#'
#'   file.exists(catalogue)
#'
#'   unlink(example_path, recursive = TRUE)
#' }
#'
create_illustration_catalogue <- function(
  rel_path = ".",
  folders = c("png", "jpg", "images"),
  file_mask = "\\.(png|jpg|jpeg|svg)$",
  filename_stem = "illustration_catalogue",
  title = "Illustration Catalogue",
  subtitle = "Reusable visual assets",
  image_width = "90%",
  svg_width = 1800L
) {
  # Validate starting directory -------------------------------------------

  if (!dir.exists(rel_path)) {
    stop("Starting directory not found: ", rel_path)
  }

  rel_path <- normalizePath(
    rel_path,
    winslash = "/",
    mustWork = TRUE
  )

  # Temporarily change working directory ----------------------------------

  original_wd <- getwd()

  on.exit(
    setwd(original_wd),
    add = TRUE
  )

  setwd(rel_path)

  # Normalise selected folders --------------------------------------------

  folders <- unique(
    sub("/+$", "", gsub("\\\\", "/", folders))
  )

  folders <- sub("^\\./", "", folders)

  # Heading with optional page break --------------------------------------

  folder_heading <- function(path, level) {
    output <- character()

    if (level <= 2L) {
      output <- c(
        "{{< pagebreak >}}",
        ""
      )
    }

    c(
      output,
      paste(
        strrep("#", min(level, 6L)),
        basename(path)
      ),
      ""
    )
  }

  # Recursive folder processing -------------------------------------------

  catalogue_folder <- function(path, level = 1L) {
    if (!dir.exists(path)) {
      warning("Directory not found: ", path)
      return(character())
    }

    output <- folder_heading(path, level)

    # Images directly in the current folder

    images <- list.files(
      path = path,
      pattern = file_mask,
      full.names = TRUE,
      recursive = FALSE,
      ignore.case = TRUE
    )

    # Exclude automatically generated previews

    images <- images[
      !grepl(
        "_preview\\.png$",
        images,
        ignore.case = TRUE
      )
    ]

    # Process images

    for (image in sort(images)) {
      image <- gsub("\\\\", "/", image)
      render_image <- image

      # Convert SVG to PNG for PDF compatibility

      if (tolower(tools::file_ext(image)) == "svg") {
        render_image <- sub(
          "\\.svg$",
          "_preview.png",
          image,
          ignore.case = TRUE
        )

        if (!file.exists(render_image) ||
          file.mtime(render_image) < file.mtime(image)) {
          rsvg::rsvg_png(
            svg = image,
            file = render_image,
            width = svg_width
          )
        }
      }

      # Add image and original filename

      output <- c(
        output,
        paste0(
          "![", basename(image), "](",
          utils::URLencode(render_image),
          "){width=", image_width, "}"
        ),
        "",
        paste0("`", image, "`"),
        ""
      )
    }

    # Recursively process immediate subfolders

    subfolders <- list.dirs(
      path = path,
      full.names = TRUE,
      recursive = FALSE
    )

    for (subfolder in sort(subfolders)) {
      output <- c(
        output,
        catalogue_folder(
          path = subfolder,
          level = level + 1L
        )
      )
    }

    output
  }

  # YAML header -----------------------------------------------------------

  qmd <- c(
    "---",
    paste0("title: ", encodeString(title, quote = '"')),
    paste0("subtitle: ", encodeString(subtitle, quote = '"')),
    "date: today",
    "papersize: A4",
    "format:",
    "  html:",
    "    toc: true",
    "    toc-depth: 5",
    "    embed-resources: true",
    "    number-sections: false",
    "  pdf:",
    "    toc: true",
    "    toc-depth: 5",
    "    number-sections: false",
    "---",
    ""
  )

  # Document body ---------------------------------------------------------

  root_folders <- unique(
    sub("/.*$", "", folders)
  )

  for (root in root_folders) {
    if (root %in% folders) {
      qmd <- c(
        qmd,
        catalogue_folder(
          path = root,
          level = 1L
        )
      )
    } else {
      qmd <- c(
        qmd,
        folder_heading(
          path = root,
          level = 1L
        )
      )

      selected_subfolders <- folders[
        startsWith(folders, paste0(root, "/"))
      ]

      for (folder in selected_subfolders) {
        qmd <- c(
          qmd,
          catalogue_folder(
            path = folder,
            level = 2L
          )
        )
      }
    }
  }

  # Write QMD -------------------------------------------------------------

  output_file <- paste0(
    filename_stem,
    ".qmd"
  )

  writeLines(
    enc2utf8(qmd),
    con = output_file,
    useBytes = TRUE
  )

  output_file <- normalizePath(
    output_file,
    winslash = "/",
    mustWork = TRUE
  )

  message("Illustration catalogue created: ", output_file)

  invisible(output_file)
}
