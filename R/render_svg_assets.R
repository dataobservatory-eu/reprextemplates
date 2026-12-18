#' Render SVG files as raster media assets
#'
#' Discover SVG files in a directory and render corresponding raster images
#' alongside their source files. Existing images in the requested format are
#' preserved by default.
#'
#' @param path A character scalar giving the root directory to search.
#'   Defaults to `here::here("images")`.
#' @param format Character scalar giving the output file extension: one of
#'   `"png"`, `"webp"`, `"jpg"` or `"tiff"`.
#' @param max_size A positive whole number giving the length, in pixels, of
#'   the longer image dimension. Images may be enlarged or reduced.
#' @param overwrite Logical scalar. If `TRUE`, replace existing raster assets.
#'   Otherwise, skip them, even if the source SVG has changed.
#' @param recursive Logical scalar. If `TRUE`, also search subdirectories.
#'
#' @details
#' SVG file extensions are matched case-insensitively. Output filenames retain
#' the source basename and replace its extension with the requested extension.
#' Rendering uses `rsvg` and preserves the aspect ratio, subject to rounding
#' to whole pixels. PNG files are written directly from the renderer; other
#' formats are encoded with `magick`. JPEG images use a white background
#' because JPEG does not support transparency.
#'
#' An unreadable SVG or failed output write does not interrupt processing
#' of the remaining files. Failures are reported in the returned table and
#' a summary warning is issued. An invalid argument or conflicting output
#' paths results in an error before processing starts.
#'
#' @return Invisibly, a tibble with one row per SVG and columns:
#'   `source`, `output`, `width`, `height`, `status` and `message`.
#'   Status is one of `"created"`, `"overwritten"`, `"skipped"` or
#'   `"error"`. Dimensions are reported for successfully rendered images;
#'   skipped and failed images have missing dimensions. An empty tibble
#'   is returned when no SVG files are found.
#' @importFrom here here
#' @importFrom magick image_background image_info image_read image_write
#' @importFrom rsvg rsvg_png
#' @importFrom tibble tibble
#' @export
#' @examples
#' assets <- tempfile("svg-assets-")
#' dir.create(assets)
#' writeLines(
#'   paste0(
#'     '<svg xmlns="http://www.w3.org/2000/svg" width="200" height="100">',
#'     '<rect width="200" height="100" fill="steelblue"/></svg>'
#'   ),
#'   file.path(assets, "example.svg")
#' )
#' result <- render_svg_assets(assets, max_size = 300L)
#' result
#' render_svg_assets(assets, max_size = 300L)
#' unlink(assets, recursive = TRUE)
render_svg_assets <- function(
  path = here("images"),
  format = c("png", "webp", "jpg", "tiff"),
  max_size = 1200L,
  overwrite = FALSE,
  recursive = TRUE
) {
  format <- match.arg(format)

  if (!is.character(path) || length(path) != 1L ||
    is.na(path) || !nzchar(path) || !dir.exists(path)) {
    stop("`path` must identify an existing directory.", call. = FALSE)
  }

  if (!is.numeric(max_size) || length(max_size) != 1L ||
    is.na(max_size) || !is.finite(max_size) || max_size < 1 ||
    max_size != floor(max_size) || max_size > .Machine$integer.max) {
    stop("`max_size` must be a positive whole number.", call. = FALSE)
  }
  max_size <- as.integer(max_size)

  if (!is.logical(overwrite) || length(overwrite) != 1L ||
    is.na(overwrite)) {
    stop("`overwrite` must be TRUE or FALSE.", call. = FALSE)
  }

  if (!is.logical(recursive) || length(recursive) != 1L ||
    is.na(recursive)) {
    stop("`recursive` must be TRUE or FALSE.", call. = FALSE)
  }

  sources <- list.files(
    path = normalizePath(path, winslash = "/", mustWork = TRUE),
    pattern = "\\.svg$",
    full.names = TRUE,
    recursive = recursive,
    ignore.case = TRUE
  )
  sources <- sources[!dir.exists(sources)]
  outputs <- sub("\\.svg$", paste0(".", format), sources, ignore.case = TRUE)

  if (anyDuplicated(outputs)) {
    stop("Multiple SVG files map to the same output path.", call. = FALSE)
  }

  result <- tibble(
    source = sources,
    output = outputs,
    width = rep(NA_integer_, length(sources)),
    height = rep(NA_integer_, length(sources)),
    status = rep(NA_character_, length(sources)),
    message = rep(NA_character_, length(sources))
  )

  render_one <- function(source, output) {
    if (dir.exists(output)) {
      stop("The output path is an existing directory.")
    }
    existed <- file.exists(output)
    if (existed && !overwrite) {
      return(list(status = "skipped"))
    }

    # Probe the orientation using a small proportional rendering. Only
    # one dimension is passed to rsvg to preserve the aspect ratio.
    probe <- image_info(image_read(rsvg_png(source, width = 64L)))
    if (probe$width >= probe$height) {
      bitmap <- rsvg_png(source, width = max_size)
    } else {
      bitmap <- rsvg_png(source, height = max_size)
    }

    image <- image_read(bitmap)
    info <- image_info(image)

    # A nearly square SVG can look square in the small probe. Correct
    # the constrained dimension if that rounding affects the final size.
    if (max(info$width, info$height) != max_size) {
      if (info$width >= info$height) {
        bitmap <- rsvg_png(source, width = max_size)
      } else {
        bitmap <- rsvg_png(source, height = max_size)
      }
      image <- image_read(bitmap)
      info <- image_info(image)
    }

    if (max(info$width, info$height) != max_size) {
      stop("The renderer did not return the requested maximum dimension.")
    }

    # Finish encoding before touching the destination file.
    temporary <- tempfile(
      pattern = ".svg-asset-",
      tmpdir = dirname(output),
      fileext = paste0(".", format)
    )
    on.exit(unlink(temporary), add = TRUE)

    if (format == "png") {
      writeBin(bitmap, temporary)
    } else {
      if (format == "jpg") {
        image <- image_background(image, color = "white", flatten = TRUE)
      }
      image_write(
        image,
        path = temporary,
        format = if (format == "jpg") "jpeg" else format
      )
    }

    if (!file.copy(temporary, output, overwrite = overwrite)) {
      stop("Unable to write the output file.")
    }

    list(
      width = as.integer(info$width),
      height = as.integer(info$height),
      status = if (existed) "overwritten" else "created"
    )
  }

  for (i in seq_along(sources)) {
    rendered <- tryCatch(
      render_one(sources[[i]], outputs[[i]]),
      error = function(e) {
        list(status = "error", message = conditionMessage(e))
      }
    )

    result$status[[i]] <- rendered$status
    if (!is.null(rendered$width)) {
      result$width[[i]] <- rendered$width
      result$height[[i]] <- rendered$height
    }
    if (!is.null(rendered$message)) {
      result$message[[i]] <- rendered$message
    }
  }

  failures <- sum(result$status == "error")
  if (failures > 0L) {
    warning(
      sprintf(
        "%d SVG asset(s) could not be rendered; see the returned table.",
        failures
      ),
      call. = FALSE
    )
  }

  invisible(result)
}
