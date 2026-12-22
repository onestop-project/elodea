test_that("filter_data() returns error on invalid `establishmentMeans`", {
  skip_if_offline()
  vcr::local_cassette("filter_fishes")

  datasetKey_fishes <- 30842
  taxa <- get_taxa(datasetKey_fishes)
  distributions <- get_distributions(datasetKey_fishes, taxa)

  expect_error(
    filter_data(
      taxa, distributions, establishment_means = "native introduced"
      ),
     class = "elodea_error_invalid_establishmentMeans"
  )

  expect_error(
    filter_data(
      taxa, distributions, c("introduced", "native introduced")
    ),
    class = "elodea_error_invalid_establishmentMeans"
  )

  expect_error(
    filter_data(
      taxa, distributions, establishment_means = NA_character_
    ),
    class = "elodea_error_invalid_establishmentMeans"
  )
})

test_that("filter_data() filters on establishmentMeans", {
  skip_if_offline()
  vcr::local_cassette("filter_fishes")

  datasetKey_fishes <- 30842
  taxa <- get_taxa(datasetKey_fishes)
  distributions <- get_distributions(datasetKey_fishes, taxa)

  expect_no_error(filter_data(taxa, distributions))
  expect_no_error(
    filter_data(
      taxa, distributions, establishment_means = c("introduced", "native")
      )
  )
  expect_no_error(
    filter_data(taxa, distributions, establishment_means = "native")
  )
})

test_that("filter_data() returns the expected files for an existing checklist", {
  skip_if_offline()
  vcr::local_cassette("filter_fishes")

  datasetKey_fishes <- 30842
  taxa <- get_taxa(datasetKey_fishes)
  distributions <- get_distributions(datasetKey_fishes, taxa)
  output <- filter_data(taxa, distributions)

  # The returned output is of type list
  expect_type(output, "list")

  # The returned output is a list with 3 data frames
  expect_length(output, 3)
  expect_equal(class(output$taxa), c("tbl_df", "tbl", "data.frame"))
  expect_equal(class(output$distribution), c("tbl_df", "tbl", "data.frame"))
  expect_equal(class(output$notes), c("tbl_df", "tbl", "data.frame"))

  # Check that taxa has the expected columns
  taxa_expected_columns <- c(
    "taxonID",
    "taxonKey",
    "scientificName",
    "taxonRank"
  )
  expect_equal(names(output$taxa), taxa_expected_columns)

  # Check that distributions has the expected columns
  distributions_expected_columns <- c(
    "taxonID",
    "taxonKey",
    "countryCode",
    "establishmentMeans",
    "degreeOfEstablishment",
    "pathway",
    "eventDate",
    "source"
  )
  expect_equal(names(output$distributions), distributions_expected_columns)

  # Check that notes has the expected columns
  notes_expected_columns <- c(
    "taxonID",
    "usage_id",
    "scientificName",
    "action",
    "acceptedKey",
    "acceptedName"
  )
  expect_equal(names(output$notes), notes_expected_columns)

  # Write output for snapshot
  directory <- withr::local_tempdir(pattern = "fishes")
  taxa_path <- file.path(directory, "taxa.csv")
  distributions_path <- file.path(directory, "distributions.csv")
  notes_path <- file.path(directory, "notes.csv")
  readr::write_csv(output$taxa, taxa_path, na = "")
  readr::write_csv(output$distributions, distributions_path, na = "")
  readr::write_csv(output$notes, notes_path, na = "")

  # Test snapshots
  expect_snapshot_file(taxa_path)
  expect_snapshot_file(distributions_path)
  expect_snapshot_file(notes_path)
})

test_that("filter_data() filters on establishmentMeans", {
  skip_if_offline()
  vcr::local_cassette("filter_ants")

  datasetKey <- 287027
  taxa <- get_taxa(datasetKey)
  distributions <- get_distributions(datasetKey, taxa)
  output_native <- filter_data(
    taxa, distributions, establishment_means = c("native")
  )
  output_introduced <- filter_data(
    taxa, distributions, establishment_means = c("introduced")
  )
  output_native_and_introduced <- filter_data(
    taxa, distributions, establishment_means = c("native", "introduced")
  )
  output_null <- filter_data(
    taxa, distributions, establishment_means = NULL
  )

  expect_equal(unique(output_native$distributions$establishmentMeans), "native")
  expect_equal(
    unique(output_introduced$distributions$establishmentMeans),
    "introduced"
    )
  expect_equal(
    unique(output_native_and_introduced$distributions$establishmentMeans),
    c("native", "introduced")
    )
  expect_equal(
    unique(output_null$distributions$establishmentMeans),
    c("native", "introduced")
  )
})

test_that("filter_data() returns the expected output for a dummy checklist", {
  taxa <-
    # 1. All good
    dplyr::tibble(
      usage_id = "64KGJ",
      taxonID = "all_good",
      scientificName = "Acipenser ruthenus Linnaeus, 1758",
      taxonomicStatus = "accepted",
      acceptedKey = "64KGJ",
      acceptedName = "Acipenser ruthenus Linnaeus, 1758",
      acceptedTaxonRank = "species"
    ) |>
    # 2. `scientificName` need to be replaced with correct COL name
    dplyr::add_row(
      usage_id = "44646",
      taxonID = "scientificname_different_from_col",
      scientificName = "Monochamus sutor (LinnÃ©, 1758)",
      taxonomicStatus = "accepted",
      acceptedKey = "44646",
      acceptedName = "Monochamus sutor (Linnaeus, 1758)",
      acceptedTaxonRank = "species"
    ) |>
    # 3. `key`s and `scientificName` need to be replaced with accepted values
    dplyr::add_row(
      usage_id = "9CMQ7",
      taxonID = "synonym", #1004
      scientificName = "Acacia cyanophylla",
      taxonomicStatus = "synonym",
      acceptedKey = "64BRL",
      acceptedName = "Acacia saligna (Labill.) H.L.Wendl.",
      acceptedTaxonRank = "species"
    ) |>
    # 4. Record needs to be removed because `usage_id` is missing
    # (no match with COL)
    dplyr::add_row(
      usage_id = NA_character_,
      taxonID = "no_usage_id",
      scientificName = "Mystery mystery",
      taxonomicStatus = NA_character_,
      acceptedKey = NA_character_,
      acceptedName = NA_character_,
      acceptedTaxonRank = NA_character_
    ) |>
    # 5. Record needs to be removed because there is no matching distribution
    dplyr::add_row(
      usage_id = "7DRXB",
      taxonID = "distribution_missing",
      scientificName = "Urnatella gracilis Leidy, 1851",
      taxonomicStatus = "accepted",
      acceptedKey = "7DRXB",
      acceptedName = "Urnatella gracilis Leidy, 1851",
      acceptedTaxonRank = "species"
    ) |>
    # 6. Record needs to be removed because `establishmentMeans` is not in the filter
    dplyr::add_row(
      usage_id = "7B8WM",
      taxonID = "establishmentMeans_not_introduced",
      scientificName = "Synchytrium endobioticum (Schilb.) Percival",
      taxonomicStatus = "accepted",
      acceptedKey = "7B8WM",
      acceptedName = "Synchytrium endobioticum (Schilb.) Percival",
      acceptedTaxonRank = "species"
    )

  distributions <-
    # 1. All good
    dplyr::tibble(
      taxonID = "all_good",
      countryCode = "BE",
      establishmentMeans = "introduced",
      degreeOfEstablishment = "casual",
      pathway = "aquacultureMariculture",
      eventDate = 2000,
      source = NA_character_
    ) |>
    dplyr::add_row(
      taxonID = "all_good",
      countryCode = "BE",
      establishmentMeans = "introduced",
      degreeOfEstablishment = "casual",
      pathway = "pet",
      eventDate = 2000,
      source = NA_character_
    ) |>
    dplyr::add_row(
      taxonID = "scientificname_different_from_col",
      countryCode = "AD",
      establishmentMeans = "introduced",
      degreeOfEstablishment = NA_character_,
      pathway = NA_character_,
      eventDate = NA_integer_,
      source = NA_character_
    ) |>
    dplyr::add_row(
      taxonID = "synonym",
      countryCode = "AL",
      establishmentMeans = "introduced",
      degreeOfEstablishment = NA_character_,
      pathway = NA_character_,
      eventDate = NA_integer_,
      source = NA_character_
    ) |>
    # 4. Record needs to be removed because `usage_id` is missing
    dplyr::add_row(
      taxonID = "no_usage_id",
      countryCode = "AT",
      establishmentMeans = "introduced",
      degreeOfEstablishment = NA_character_,
      pathway = NA_character_,
      eventDate = NA_integer_,
      source = NA_character_
    ) |>
    # 5. Record needs to be removed because `establishmentMeans` is not
    # `introduced`
    dplyr::add_row(
      taxonID = "establishmentMeans_not_introduced",
      countryCode = "AT",
      establishmentMeans = NA_character_,
      degreeOfEstablishment = NA_character_,
      pathway = NA_character_,
      eventDate = NA_integer_,
    )

  expected_taxa <-
    # 1. All good
    dplyr::tibble(
      taxonID = "all_good",
      taxonKey = "64KGJ",
      scientificName = "Acipenser ruthenus Linnaeus, 1758",
      taxonRank = "species"
    ) |>
    # 2. `scientificName` is replaced with correct backbone name
    dplyr::add_row(
      taxonID = "scientificname_different_from_col",
      taxonKey = "44646",
      scientificName = "Monochamus sutor (Linnaeus, 1758)",
      taxonRank = "species"
    ) |>
    # 3. `taxonKey` and `scientificName` are replaced with accepted values
    dplyr::add_row(
      taxonID = "synonym",
      taxonKey = "64BRL",
      scientificName = "Acacia saligna (Labill.) H.L.Wendl.",
      taxonRank = "species"
    )

  expected_distributions <-
    dplyr::tibble(
      taxonID = "all_good",
      taxonKey = "64KGJ",
      countryCode = "BE",
      establishmentMeans = "introduced",
      degreeOfEstablishment = "casual",
      pathway = "aquacultureMariculture",
      eventDate = 2000,
      source = NA_character_
    ) |>
    dplyr::add_row(
      taxonID = "all_good",
      taxonKey = "64KGJ",
      countryCode = "BE",
      establishmentMeans = "introduced",
      degreeOfEstablishment = "casual",
      pathway = "pet",
      eventDate = 2000,
      source = NA_character_
    ) |>
    dplyr::add_row(
      taxonID = "scientificname_different_from_col",
      taxonKey = "44646",
      countryCode = "AD",
      establishmentMeans = "introduced",
      degreeOfEstablishment = NA_character_,
      pathway = NA_character_,
      eventDate = NA_integer_,
      source = NA_character_
    ) |>
    dplyr::add_row(
      taxonID = "synonym",
      taxonKey = "64BRL",
      countryCode = "AL",
      establishmentMeans = "introduced",
      degreeOfEstablishment = NA_character_,
      pathway = NA_character_,
      eventDate = NA_integer_,
      source = NA_character_
    )

  expected_notes <-
    dplyr::tibble(
      taxonID = "scientificname_different_from_col",
      usage_id = "44646",
      scientificName = "Monochamus sutor (LinnÃ©, 1758)",
      action = "scientificName_replaced_by_col_name",
      acceptedKey = "44646",
      acceptedName = "Monochamus sutor (Linnaeus, 1758)"
    ) |>
    dplyr::add_row(
      taxonID = "synonym",
      usage_id = "9CMQ7",
      scientificName = "Acacia cyanophylla",
      action = "merged_with_accepted",
      acceptedKey = "64BRL",
      acceptedName = "Acacia saligna (Labill.) H.L.Wendl."
    ) |>
    dplyr::add_row(
      taxonID = "no_usage_id",
      usage_id = NA_character_,
      scientificName = "Mystery mystery",
      action = "not_matched_with_col",
      acceptedKey = NA_character_,
      acceptedName = NA_character_
    ) |>
    dplyr::add_row(
      taxonID = "distribution_missing",
      usage_id = "7DRXB",
      scientificName = "Urnatella gracilis Leidy, 1851",
      action = "no_matching_distribution",
      acceptedKey = "7DRXB",
      acceptedName = "Urnatella gracilis Leidy, 1851"
    ) |>
    dplyr::add_row(
      taxonID = "establishmentMeans_not_introduced",
      usage_id = "7B8WM",
      scientificName = "Synchytrium endobioticum (Schilb.) Percival",
      action = "filtered_on_establishmentMeans",
      acceptedKey = "7B8WM",
      acceptedName = "Synchytrium endobioticum (Schilb.) Percival"
    )

  output <- filter_data(taxa, distributions, establishment_means = "introduced")
  expect_equal(output$taxa, expected_taxa)
  expect_equal(output$distributions, expected_distributions)
  expect_equal(output$notes, expected_notes)
})
