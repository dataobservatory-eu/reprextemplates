make_catalogue_fixture <- function() {
  fixture_path <- system.file(
    "testdata", "media-table",
    package = "reprextemplates",
    mustWork = TRUE
  )

  test_path <- tempfile(
    pattern = "illustration-catalogue-",
    tmpdir = tempdir()
  )

  dir.create(test_path)

  folders <- c(
    "jpg",
    "jpg/media-table",
    "jpg/media-table/details",
    "images",
    "images/betwixt"
  )

  for (folder in folders) {
    dir.create(
      file.path(test_path, folder),
      recursive = TRUE,
      showWarnings = FALSE
    )
  }

  file.copy(
    from = file.path(
      fixture_path,
      "P7101565_thumbnail.jpg"
    ),
    to = file.path(
      test_path,
      "jpg/media-table"
    )
  )

  file.copy(
    from = file.path(
      fixture_path,
      "P7101622_thumbnail.jpg"
    ),
    to = file.path(
      test_path,
      "jpg/media-table/details"
    )
  )

  file.copy(
    from = file.path(
      fixture_path,
      "P7101623_thumbnail.jpg"
    ),
    to = file.path(
      test_path,
      "images/betwixt"
    )
  )

  test_path
}

test_that("folder hierarchy is represented by Markdown headings", {
  test_path <- make_catalogue_fixture()
  on.exit(unlink(test_path, recursive = TRUE), add = TRUE)

  result <- create_illustration_catalogue(
    rel_path = test_path,
    folders = c("jpg", "images")
  )

  content <- readLines(result, warn = FALSE)

  headings <- grep(
    "^#{1,6} ",
    content,
    value = TRUE
  )

  expect_identical(
    headings,
    c(
      "# jpg",
      "## media-table",
      "### details",
      "# images",
      "## betwixt"
    )
  )
})

test_that("illustrations are discovered recursively", {
  test_path <- make_catalogue_fixture()
  on.exit(unlink(test_path, recursive = TRUE), add = TRUE)

  result <- create_illustration_catalogue(
    rel_path = test_path,
    folders = c("jpg", "images")
  )

  content <- readLines(result, warn = FALSE)

  image_lines <- grep(
    "^!\\[",
    content,
    value = TRUE
  )

  expect_length(image_lines, 3L)

  expect_true(any(grepl(
    "P7101565_thumbnail.jpg",
    image_lines,
    fixed = TRUE
  )))

  expect_true(any(grepl(
    "P7101622_thumbnail.jpg",
    image_lines,
    fixed = TRUE
  )))

  expect_true(any(grepl(
    "P7101623_thumbnail.jpg",
    image_lines,
    fixed = TRUE
  )))
})

test_that("folder hierarchy is represented by Markdown headings", {
  test_path <- make_catalogue_fixture()
  on.exit(unlink(test_path, recursive = TRUE), add = TRUE)

  result <- create_illustration_catalogue(
    rel_path = test_path,
    folders = c("jpg", "images")
  )

  content <- readLines(result, warn = FALSE)

  headings <- grep(
    "^#{1,6} ",
    content,
    value = TRUE
  )

  expect_identical(
    headings,
    c(
      "# jpg",
      "## media-table",
      "### details",
      "# images",
      "## betwixt"
    )
  )
})


make_catalogue_fixture <- function() {
  fixture_path <- system.file(
    "testdata", "media-table",
    package = "reprextemplates",
    mustWork = TRUE
  )

  test_path <- tempfile(
    pattern = "illustration-catalogue-",
    tmpdir = tempdir()
  )

  dir.create(test_path)

  folders <- c(
    "jpg",
    "jpg/media-table",
    "jpg/media-table/details",
    "images",
    "images/betwixt"
  )

  for (folder in folders) {
    dir.create(
      file.path(test_path, folder),
      recursive = TRUE,
      showWarnings = FALSE
    )
  }

  file.copy(
    from = file.path(
      fixture_path,
      "P7101565_thumbnail.jpg"
    ),
    to = file.path(
      test_path,
      "jpg/media-table"
    )
  )

  file.copy(
    from = file.path(
      fixture_path,
      "P7101622_thumbnail.jpg"
    ),
    to = file.path(
      test_path,
      "jpg/media-table/details"
    )
  )

  file.copy(
    from = file.path(
      fixture_path,
      "P7101623_thumbnail.jpg"
    ),
    to = file.path(
      test_path,
      "images/betwixt"
    )
  )

  test_path
}

test_that("only selected folders are included", {
  test_path <- make_catalogue_fixture()
  on.exit(unlink(test_path, recursive = TRUE), add = TRUE)

  result <- create_illustration_catalogue(
    rel_path = test_path,
    folders = "jpg/media-table"
  )

  content <- readLines(result, warn = FALSE)

  expect_true("# jpg" %in% content)
  expect_true("## media-table" %in% content)
  expect_true("### details" %in% content)

  expect_false("# images" %in% content)
  expect_false("## betwixt" %in% content)

  expect_length(
    grep("^!\\[", content),
    2L
  )
})


test_that("the file mask controls illustration selection", {
  test_path <- make_catalogue_fixture()
  on.exit(unlink(test_path, recursive = TRUE), add = TRUE)

  result <- create_illustration_catalogue(
    rel_path = test_path,
    folders = c("jpg", "images"),
    file_mask = "P7101565.*\\.jpg$"
  )

  content <- readLines(result, warn = FALSE)

  image_lines <- grep(
    "^!\\[",
    content,
    value = TRUE
  )

  expect_length(image_lines, 1L)

  expect_true(grepl(
    "P7101565_thumbnail.jpg",
    image_lines,
    fixed = TRUE
  ))
})

test_that("filename and document metadata are configurable", {
  test_path <- make_catalogue_fixture()
  on.exit(unlink(test_path, recursive = TRUE), add = TRUE)

  result <- create_illustration_catalogue(
    rel_path = test_path,
    folders = "jpg",
    filename_stem = "photograph_catalogue",
    title = "Photograph Catalogue",
    subtitle = "Test illustrations",
    image_width = "75%"
  )

  content <- readLines(result, warn = FALSE)

  expect_identical(
    basename(result),
    "photograph_catalogue.qmd"
  )

  expect_true(
    'title: "Photograph Catalogue"' %in% content
  )

  expect_true(
    'subtitle: "Test illustrations"' %in% content
  )

  expect_true("papersize: A4" %in% content)

  image_lines <- grep(
    "^!\\[",
    content,
    value = TRUE
  )

  expect_true(all(grepl(
    "{width=75%}",
    image_lines,
    fixed = TRUE
  )))
})

test_that("image references use relative paths", {
  test_path <- make_catalogue_fixture()
  on.exit(unlink(test_path, recursive = TRUE), add = TRUE)

  result <- create_illustration_catalogue(
    rel_path = test_path,
    folders = "jpg"
  )

  content <- readLines(result, warn = FALSE)

  expect_true(
    paste0(
      "`jpg/media-table/",
      "P7101565_thumbnail.jpg`"
    ) %in% content
  )

  expect_true(
    paste0(
      "`jpg/media-table/details/",
      "P7101622_thumbnail.jpg`"
    ) %in% content
  )

  image_lines <- grep(
    "^!\\[",
    content,
    value = TRUE
  )

  expect_false(any(grepl(
    normalizePath(test_path, winslash = "/"),
    image_lines,
    fixed = TRUE
  )))
})

test_that("generated PNG previews are excluded", {
  test_path <- make_catalogue_fixture()
  on.exit(unlink(test_path, recursive = TRUE), add = TRUE)

  file.create(
    file.path(
      test_path,
      "jpg",
      "example_preview.png"
    )
  )

  result <- create_illustration_catalogue(
    rel_path = test_path,
    folders = "jpg"
  )

  content <- readLines(result, warn = FALSE)

  expect_false(any(grepl(
    "example_preview.png",
    content,
    fixed = TRUE
  )))

  expect_length(
    grep("^!\\[", content),
    2L
  )
})

test_that("the original working directory is restored", {
  test_path <- make_catalogue_fixture()
  on.exit(unlink(test_path, recursive = TRUE), add = TRUE)

  original_wd <- getwd()

  create_illustration_catalogue(
    rel_path = test_path,
    folders = "jpg"
  )

  expect_identical(
    getwd(),
    original_wd
  )
})

test_that("a missing starting directory generates an error", {
  missing_path <- tempfile(tmpdir = tempdir())

  expect_error(
    create_illustration_catalogue(
      rel_path = missing_path
    ),
    "Starting directory not found"
  )
})


test_that("missing selected folders generate warnings", {
  test_path <- make_catalogue_fixture()
  on.exit(unlink(test_path, recursive = TRUE), add = TRUE)

  expect_warning(
    result <- create_illustration_catalogue(
      rel_path = test_path,
      folders = c("jpg", "nonexistent")
    ),
    "Directory not found"
  )

  expect_true(file.exists(result))
})


test_that("SVG illustrations are converted to PNG previews", {
  skip_if_not_installed("rsvg")

  test_path <- tempfile(
    pattern = "svg-catalogue-",
    tmpdir = tempdir()
  )

  dir.create(test_path)

  on.exit(unlink(test_path, recursive = TRUE), add = TRUE)

  dir.create(file.path(test_path, "images"))

  svg_path <- file.path(
    test_path,
    "images",
    "example.svg"
  )

  writeLines(
    c(
      '<svg xmlns="http://www.w3.org/2000/svg"',
      '     width="100" height="100">',
      '  <rect width="100" height="100" fill="blue"/>',
      "</svg>"
    ),
    con = svg_path
  )

  result <- create_illustration_catalogue(
    rel_path = test_path,
    folders = "images",
    svg_width = 100L
  )

  preview_path <- file.path(
    test_path,
    "images",
    "example_preview.png"
  )

  expect_true(file.exists(preview_path))
  expect_true(file.exists(svg_path))
  expect_gt(file.size(preview_path), 0)

  content <- readLines(result, warn = FALSE)

  expect_true(
    "![example.svg](images/example_preview.png){width=90%}" %in%
      content
  )

  expect_true(
    "`images/example.svg`" %in% content
  )

  # Regenerate the catalogue
  result <- create_illustration_catalogue(
    rel_path = test_path,
    folders = "images",
    svg_width = 100L
  )

  content <- readLines(result, warn = FALSE)

  # The preview must not become a separate catalogue entry
  expect_length(
    grep("^!\\[", content),
    1L
  )
})
