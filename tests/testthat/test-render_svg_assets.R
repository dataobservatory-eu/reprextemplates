# tests/testthat/test-render_svg_assets.R

# Fixture generator -------------------------------------------------------

create_svg_fixture <- function(path, width = 200L, height = 100L) {
  dir.create(
    dirname(path),
    recursive = TRUE,
    showWarnings = FALSE
  )

  svg <- sprintf(
    paste0(
      '<svg xmlns="http://www.w3.org/2000/svg" ',
      'width="%d" height="%d" viewBox="0 0 %d %d">',
      '<rect width="%d" height="%d" fill="steelblue"/>',
      '</svg>'
    ),
    width, height,
    width, height,
    width, height
  )

  writeLines(svg, path)

  invisible(path)
}


# Temporary directory helper ----------------------------------------------

with_svg_fixture_dir <- function(code) {
  path <- tempfile(
    pattern = "reprextemplates-svg-",
    tmpdir = tempdir()
  )

  dir.create(path)

  on.exit(
    unlink(path, recursive = TRUE),
    add = TRUE
  )

  code(path)
}


# Landscape images --------------------------------------------------------

test_that("landscape SVG files are rendered proportionally", {
  with_svg_fixture_dir(function(path) {
    source <- create_svg_fixture(
      file.path(path, "landscape.svg"),
      width = 200L,
      height = 100L
    )

    result <- render_svg_assets(
      path = path,
      format = "png",
      max_size = 600L
    )

    expect_s3_class(result, "tbl_df")
    expect_equal(nrow(result), 1L)

    expect_true(file.exists(source))
    expect_true(file.exists(file.path(path, "landscape.png")))

    expect_equal(result$width, 600L)
    expect_equal(result$height, 300L)
    expect_equal(result$status, "created")

    info <- magick::image_info(
      magick::image_read(result$output)
    )

    expect_equal(info$width, 600L)
    expect_equal(info$height, 300L)
  })
})


# Portrait images ---------------------------------------------------------

test_that("portrait SVG files are rendered proportionally", {
  with_svg_fixture_dir(function(path) {
    create_svg_fixture(
      file.path(path, "portrait.svg"),
      width = 100L,
      height = 200L
    )

    result <- render_svg_assets(
      path = path,
      max_size = 600L
    )

    expect_equal(result$width, 300L)
    expect_equal(result$height, 600L)
    expect_equal(result$status, "created")
  })
})


# Square images -----------------------------------------------------------

test_that("square SVG files retain their aspect ratio", {
  with_svg_fixture_dir(function(path) {
    create_svg_fixture(
      file.path(path, "square.svg"),
      width = 100L,
      height = 100L
    )

    result <- render_svg_assets(
      path = path,
      max_size = 400L
    )

    expect_equal(result$width, 400L)
    expect_equal(result$height, 400L)
  })
})


# Nearly square images ----------------------------------------------------

test_that("nearly square images respect the maximum dimension", {
  with_svg_fixture_dir(function(path) {
    create_svg_fixture(
      file.path(path, "near-square.svg"),
      width = 1000L,
      height = 1001L
    )

    result <- render_svg_assets(
      path = path,
      max_size = 1200L
    )

    expect_equal(result$status, "created")
    expect_equal(max(result$width, result$height), 1200L)
    expect_gte(result$height, result$width)
  })
})


# Recursive discovery -----------------------------------------------------

test_that("SVG discovery includes nested directories", {
  with_svg_fixture_dir(function(path) {
    create_svg_fixture(
      file.path(path, "root.svg")
    )

    create_svg_fixture(
      file.path(path, "nested", "child.svg")
    )

    create_svg_fixture(
      file.path(path, "nested", "deeper", "grandchild.svg")
    )

    result <- render_svg_assets(
      path = path,
      recursive = TRUE
    )

    expect_equal(nrow(result), 3L)
    expect_true(all(result$status == "created"))
    expect_true(all(file.exists(result$output)))
  })
})


test_that("non-recursive discovery excludes nested directories", {
  with_svg_fixture_dir(function(path) {
    create_svg_fixture(
      file.path(path, "root.svg")
    )

    create_svg_fixture(
      file.path(path, "nested", "child.svg")
    )

    result <- render_svg_assets(
      path = path,
      recursive = FALSE
    )

    expect_equal(nrow(result), 1L)
    expect_equal(basename(result$source), "root.svg")

    expect_false(
      file.exists(file.path(path, "nested", "child.png"))
    )
  })
})


# File extension handling -------------------------------------------------

test_that("SVG extensions are matched case-insensitively", {
  with_svg_fixture_dir(function(path) {
    create_svg_fixture(
      file.path(path, "uppercase.SVG")
    )

    create_svg_fixture(
      file.path(path, "mixed.Svg")
    )

    writeLines(
      "Not an SVG",
      file.path(path, "notes.txt")
    )

    result <- render_svg_assets(path = path)

    expect_equal(nrow(result), 2L)
    expect_true(file.exists(file.path(path, "uppercase.png")))
    expect_true(file.exists(file.path(path, "mixed.png")))
  })
})


# Existing assets ---------------------------------------------------------

test_that("existing raster assets are skipped by default", {
  with_svg_fixture_dir(function(path) {
    create_svg_fixture(
      file.path(path, "existing.svg")
    )

    first <- render_svg_assets(
      path = path,
      max_size = 400L
    )

    hash_before <- tools::md5sum(first$output)

    second <- render_svg_assets(
      path = path,
      max_size = 800L
    )

    hash_after <- tools::md5sum(second$output)

    expect_equal(first$status, "created")
    expect_equal(second$status, "skipped")
    expect_equal(hash_before, hash_after)

    expect_true(is.na(second$width))
    expect_true(is.na(second$height))
  })
})


test_that("overwrite regenerates existing raster assets", {
  with_svg_fixture_dir(function(path) {
    create_svg_fixture(
      file.path(path, "existing.svg")
    )

    first <- render_svg_assets(
      path = path,
      max_size = 400L
    )

    second <- render_svg_assets(
      path = path,
      max_size = 800L,
      overwrite = TRUE
    )

    expect_equal(first$status, "created")
    expect_equal(second$status, "overwritten")

    expect_equal(second$width, 800L)
    expect_equal(second$height, 400L)

    info <- magick::image_info(
      magick::image_read(second$output)
    )

    expect_equal(info$width, 800L)
    expect_equal(info$height, 400L)
  })
})


# Supported output formats ------------------------------------------------

test_that("PNG assets are generated successfully", {
  with_svg_fixture_dir(function(path) {
    create_svg_fixture(file.path(path, "example.svg"))

    result <- render_svg_assets(
      path = path,
      format = "png"
    )

    expect_equal(result$status, "created")
    expect_equal(basename(result$output), "example.png")

    info <- magick::image_info(
      magick::image_read(result$output)
    )

    expect_equal(info$format, "PNG")
  })
})


test_that("JPEG assets are generated successfully", {
  with_svg_fixture_dir(function(path) {
    create_svg_fixture(file.path(path, "example.svg"))

    result <- render_svg_assets(
      path = path,
      format = "jpg"
    )

    expect_equal(result$status, "created")
    expect_equal(basename(result$output), "example.jpg")

    info <- magick::image_info(
      magick::image_read(result$output)
    )

    expect_equal(info$format, "JPEG")
  })
})


test_that("WebP assets are generated successfully", {
  skip_if(
    isFALSE(magick::magick_config()$webp),
    "WebP encoding is unavailable."
  )

  with_svg_fixture_dir(function(path) {
    create_svg_fixture(file.path(path, "example.svg"))

    result <- render_svg_assets(
      path = path,
      format = "webp"
    )

    expect_equal(result$status, "created")
    expect_equal(basename(result$output), "example.webp")

    info <- magick::image_info(
      magick::image_read(result$output)
    )

    expect_equal(info$format, "WEBP")
  })
})


test_that("TIFF assets are generated successfully", {
  with_svg_fixture_dir(function(path) {
    create_svg_fixture(file.path(path, "example.svg"))

    result <- render_svg_assets(
      path = path,
      format = "tiff"
    )

    expect_equal(result$status, "created")
    expect_equal(basename(result$output), "example.tiff")

    info <- magick::image_info(
      magick::image_read(result$output)
    )

    expect_equal(info$format, "TIFF")
  })
})


# Source preservation -----------------------------------------------------

test_that("rendering does not modify the source SVG", {
  with_svg_fixture_dir(function(path) {
    source <- create_svg_fixture(
      file.path(path, "original.svg")
    )

    hash_before <- tools::md5sum(source)

    render_svg_assets(
      path = path,
      overwrite = TRUE
    )

    expect_equal(
      tools::md5sum(source),
      hash_before
    )
  })
})


# Empty directories -------------------------------------------------------

test_that("empty directories return an empty tibble", {
  with_svg_fixture_dir(function(path) {
    result <- render_svg_assets(path = path)

    expect_s3_class(result, "tbl_df")
    expect_equal(nrow(result), 0L)

    expect_named(
      result,
      c(
        "source",
        "output",
        "width",
        "height",
        "status",
        "message"
      )
    )
  })
})


# Argument validation -----------------------------------------------------

test_that("invalid arguments are rejected", {
  with_svg_fixture_dir(function(path) {
    expect_error(
      render_svg_assets(
        path = file.path(path, "missing")
      ),
      "existing directory"
    )

    expect_error(
      render_svg_assets(path, format = "gif")
    )

    expect_error(
      render_svg_assets(path, max_size = 0),
      "positive whole number"
    )

    expect_error(
      render_svg_assets(path, max_size = -100),
      "positive whole number"
    )

    expect_error(
      render_svg_assets(path, max_size = 12.5),
      "positive whole number"
    )

    expect_error(
      render_svg_assets(path, max_size = NA_real_),
      "positive whole number"
    )

    expect_error(
      render_svg_assets(path, overwrite = NA),
      "TRUE or FALSE"
    )

    expect_error(
      render_svg_assets(path, recursive = "yes"),
      "TRUE or FALSE"
    )
  })
})


# Error handling ----------------------------------------------------------

test_that("a malformed SVG does not interrupt batch processing", {
  with_svg_fixture_dir(function(path) {
    create_svg_fixture(
      file.path(path, "valid.svg")
    )

    writeLines(
      "This is not valid SVG.",
      file.path(path, "invalid.svg")
    )

    expect_warning(
      result <- render_svg_assets(path = path),
      "could not be rendered"
    )

    expect_equal(nrow(result), 2L)

    valid <- result[
      basename(result$source) == "valid.svg",
    ]

    invalid <- result[
      basename(result$source) == "invalid.svg",
    ]

    expect_equal(valid$status, "created")
    expect_equal(invalid$status, "error")

    expect_true(file.exists(valid$output))
    expect_false(file.exists(invalid$output))

    expect_false(is.na(invalid$message))
  })
})
