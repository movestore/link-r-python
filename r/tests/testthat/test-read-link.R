test_that("readLink returns NULL for a buffer without rows", {
  # arrange
  buffer <- writeTempLines("timestamp_utc,track,coords_x,coords_y")

  # act
  actual <- readLink(bufferFile = buffer, metaFile = metaFileFor())

  # assert
  expect_null(actual)
})

test_that("readLink builds a move2 in the crs of meta.csv, ordered by track and time", {
  # arrange
  buffer <- writeTempLines(c(
    "timestamp_utc,track,coords_x,coords_y",
    "2021-07-01 06:46:00,b,1,2",
    "2021-07-01 06:40:00,b,3,4",
    "2021-07-01 06:40:00,a,5,6"
  ))

  # act
  actual <- readLink(bufferFile = buffer, metaFile = metaFileFor())

  # assert
  expect_true(mt_is_move2(actual))
  expect_equal(sf::st_crs(actual), sf::st_crs("EPSG:4326"))
  expect_equal(as.character(mt_track_id(actual)), c("a", "b", "b"))
  expect_equal(format(mt_time(actual), "%H:%M"), c("06:40", "06:40", "06:46"))
})

test_that("readLink reads the times in the tzone of meta.csv", {
  # arrange
  buffer <- writeTempLines(c(
    "timestamp_utc,track,coords_x,coords_y",
    "2021-07-01 06:40:00,a,1,2",
    "2021-07-01 06:46:00,a,1,2"
  ))

  # act
  actual <- readLink(bufferFile = buffer, metaFile = metaFileFor(tzone = "Asia/Kolkata"))

  # assert: 06:40 in Kolkata (UTC+05:30) is 01:10 UTC
  expect_equal(attr(mt_time(actual), "tzone"), "Asia/Kolkata")
  expect_equal(format(mt_time(actual)[1], "%Y-%m-%d %H:%M:%S", tz = "UTC"), "2021-07-01 01:10:00")
})

test_that("readLink keeps sub-second times", {
  # arrange
  buffer <- writeTempLines(c(
    "timestamp_utc,track,coords_x,coords_y",
    "2021-07-01 06:40:00.123,a,1,2",
    "2021-07-01 06:40:01.000,a,1,2"
  ))

  # act
  actual <- readLink(bufferFile = buffer, metaFile = metaFileFor())

  # assert: an absolute difference - a double at 1.6e9 seconds carries the .123 only to about 1e-7
  expect_lt(abs(as.numeric(mt_time(actual))[1] %% 1 - 0.123), 5e-4)
})

test_that("readLink turns python's True, False and missing value back into logical", {
  # arrange: pandas writes a missing value as an empty field
  buffer <- writeTempLines(c(
    "timestamp_utc,track,coords_x,coords_y,visible,comment",
    "2021-07-01 06:40:00,a,1,2,True,True story",
    "2021-07-01 06:46:00,a,1,2,False,",
    "2021-07-01 06:52:00,a,1,2,,x"
  ))

  # act
  actual <- readLink(bufferFile = buffer, metaFile = metaFileFor())

  # assert: a column with other text stays text
  expect_equal(actual$visible, c(TRUE, FALSE, NA))
  expect_type(actual$comment, "character")
})

test_that("readLink returns NULL for an empty buffer file", {
  # arrange: python writes one for an empty TrajectoryCollection
  buffer <- tempfile(fileext = ".csv")
  file.create(buffer)
  meta <- tempfile(fileext = ".csv")
  file.create(meta)

  # act
  actual <- readLink(bufferFile = buffer, metaFile = meta)

  # assert
  expect_null(actual)
})

test_that("readLink keeps column names R would not allow", {
  # arrange: the names Movebank uses in its own CSV
  buffer <- writeTempLines(c(
    "study-local-timestamp,individual-local-identifier,coords_x,coords_y,event-id",
    "2021-07-01 06:40:00,a,1,2,7",
    "2021-07-01 06:46:00,a,3,4,8"
  ))
  meta <- writeTempLines(c(
    "crs,tzone,timeColName,trackIdColName",
    "EPSG:4326,UTC,study-local-timestamp,individual-local-identifier"
  ))

  # act
  actual <- readLink(bufferFile = buffer, metaFile = meta)

  # assert
  expect_equal(mt_time_column(actual), "study-local-timestamp")
  expect_equal(mt_track_id_column(actual), "individual-local-identifier")
  expect_equal(actual[["event-id"]], c(7, 8))
})

test_that("readLink numbers a column name python wrote twice", {
  # arrange: pandas writes the index and a column of the same name side by side
  buffer <- writeTempLines(c(
    "timestamp_utc,timestamp_utc,track,coords_x,coords_y",
    "2021-07-01 06:40:00,x,a,1,2",
    "2021-07-01 06:46:00,y,a,3,4"
  ))

  # act
  actual <- readLink(bufferFile = buffer, metaFile = metaFileFor())

  # assert: the first one, the index, stays the time column
  expect_equal(format(mt_time(actual), "%H:%M"), c("06:40", "06:46"))
  expect_equal(actual[["timestamp_utc.1"]], c("x", "y"))
})
