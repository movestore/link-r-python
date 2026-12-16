test_that("linkTable carries one row per location with its coordinates, without geometry", {
  # arrange
  data <- readCase("latlon-three-tracks")

  # act
  actual <- linkTable(data = data)

  # assert
  expect_equal(nrow(actual), 12)
  expect_equal(actual$coords_x, unname(sf::st_coordinates(data)[, 1]))
  expect_equal(actual$coords_y, unname(sf::st_coordinates(data)[, 2]))
  expect_false("geometry" %in% names(actual))
})

test_that("linkTable repeats the track attributes on every row", {
  # arrange
  data <- readCase("latlon-three-tracks")

  # act
  actual <- linkTable(data = data)

  # assert
  expect_true(all(names(mt_track_data(data)) %in% names(actual)))
})

test_that("linkTable writes sfc attributes as WKT", {
  # arrange
  data <- readCase("argos-sfc")

  # act
  actual <- linkTable(data = data)

  # assert
  expect_type(actual$argos_location_1, "character")
  expect_match(actual$argos_location_1, "^POINT \\(")
})

test_that("linkTable leaves no list column behind", {
  # arrange
  data <- readCase("list-columns")

  # act
  actual <- linkTable(data = data)

  # assert
  expect_false(any(vapply(actual, is.list, logical(1))))
})

test_that("linkTable keeps the milliseconds of a midnight fix", {
  # arrange
  data <- readCase("mollweide-midnight")

  # act
  actual <- linkTable(data = data)

  # assert
  expect_true("2021-12-10 00:00:00.000" %in% actual$timestamp)
})

test_that("linkTable keeps milliseconds below the second", {
  # arrange
  data <- readCase("subsecond")

  # act
  actual <- linkTable(data = data)

  # assert
  expect_equal(actual$timestamp, c("2014-08-06 09:19:35.000", "2014-08-06 09:19:35.999", "2014-08-06 09:19:36.999", "2014-08-06 09:19:38.000"))
})

test_that("linkTable writes UTC instants, whatever the tzone", {
  # arrange
  data <- readCase("berlin")

  # act
  actual <- linkTable(data = data)

  # assert: 06:40 UTC is 08:40 in Berlin; link.csv carries the instant, meta.csv the zone
  expect_equal(actual$timestamp[1], "2021-07-01 06:40:00.000")
})

test_that("linkTable rounds to the millisecond, so a time stored just below its millisecond keeps it", {
  # arrange: 35.999 stored as 35.998999..., as 10 of 75 sub-second fixes of input2 are
  data <- readCase("subsecond")
  data[[mt_time_column(data)]] <- mt_time(data) - 1e-6

  # act
  actual <- linkTable(data = data)

  # assert
  expect_equal(actual$timestamp, c("2014-08-06 09:19:35.000", "2014-08-06 09:19:35.999", "2014-08-06 09:19:36.999", "2014-08-06 09:19:38.000"))
})

test_that("linkTable keeps a column name R would not allow, so meta.csv names a column of link.csv", {
  # arrange: Movebank's own CSV names the track id column like this, and mt_read() keeps it
  data <- mt_as_move2(
    data.frame(
      "study-local-timestamp" = as.POSIXct(c("2021-07-01 06:40:00", "2021-07-01 06:46:00"), tz = "UTC"),
      "individual-local-identifier" = c("a", "a"),
      "event-id" = c(7, 8),
      x = c(1, 3),
      y = c(2, 4),
      check.names = FALSE
    ),
    coords = c("x", "y"),
    time_column = "study-local-timestamp",
    track_id_column = "individual-local-identifier",
    crs = 4326
  )

  # act
  actual <- linkTable(data = data)

  # assert
  expect_setequal(names(actual), c("study-local-timestamp", "individual-local-identifier", "event-id", "coords_x", "coords_y"))
  expect_equal(linkMeta(data = data)$timeColName, "study-local-timestamp")
  expect_equal(linkMeta(data = data)$trackIdColName, "individual-local-identifier")
})
