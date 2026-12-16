# Derives the round-trip cases the samples lack from input1. Movebank data are UTC; the first two are
# the edge cases. The third carries the names of Movebank's own CSV, as mt_read() keeps them.
#   input1_move2loc_LatLon_berlin.rds - all of input1, displayed in Europe/Berlin
#   dst_ambiguous.rds                 - two fixes at 00:30 and 01:30 UTC on 2021-10-31, both 02:30 local
#   hyphenated_names.rds              - two fixes, with time and track id column names R would not allow
#   Rscript synthetic.R <input1.rds> <out dir>
suppressMessages(library("move2"))

args <- commandArgs(trailingOnly = TRUE)
input1 <- readRDS(args[1])

berlin <- input1
attr(berlin[[mt_time_column(berlin)]], "tzone") <- "Europe/Berlin"
saveRDS(berlin, file.path(args[2], "input1_move2loc_LatLon_berlin.rds"))

ambiguous <- input1[1:2, ]
ambiguous[[mt_time_column(ambiguous)]] <- as.POSIXct(c("2021-10-31 00:30:00", "2021-10-31 01:30:00"), tz = "UTC")
attr(ambiguous[[mt_time_column(ambiguous)]], "tzone") <- "Europe/Berlin"
saveRDS(ambiguous, file.path(args[2], "dst_ambiguous.rds"))

fixes <- input1[1:2, ]
hyphenated <- mt_as_move2(
  data.frame(
    "study-local-timestamp" = mt_time(fixes),
    "individual-local-identifier" = as.character(mt_track_id(fixes)),
    "event-id" = 1:2,
    geometry = sf::st_geometry(fixes),
    check.names = FALSE
  ),
  time_column = "study-local-timestamp",
  track_id_column = "individual-local-identifier"
)
saveRDS(hyphenated, file.path(args[2], "hyphenated_names.rds"))
