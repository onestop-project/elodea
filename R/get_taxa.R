#' Get taxa from checklist
#'
#' Gets taxonomic information of a
#' [Checklistbank](https://www.checklistbank.org/) checklist and matches the
#' [Catalogue of Life](https://www.catalogueoflife.org/) (COL)  taxonomy. Only
#' source taxa are kept, denormed higher classification taxa are removed.
#'
#' @param datasetKey Checklistbank dataset key. It can be deducted from the
#' URL of a checklist, e.g. `22856` for
#' `https://www.checklistbank.org/dataset/22856`
#' @return A `tibble` with taxonomic information of the dataset.
#' @family download functions
#' @export
#' @section Taxa details:
#' `get_taxa()` returns a `tibble` with 7 columns:
#' - `usage_id`: COL taxon key
#' - [`taxonID`](http://rs.tdwg.org/dwc/terms/taxonID): Taxon ID of
#' `scientificName`, as provided in the checklist.
#' - [`scientificName`](http://rs.tdwg.org/dwc/terms/scientificName): Original
#' scientific name of the taxon in the checklist.
#' - `taxonomicStatus`: Taxonomic status of the taxon in COL. It can be
#' `accepted`, `synonym`, `doubtful` or `NA` if the taxon is not matched with
#' COL.
#' - [`acceptedKey`](https://dwc.tdwg.org/list/#dwc_acceptedNameUsageID): COL
#' taxon key of the accepted taxon, if the source `scientificName` is a synonym.
#' - [`acceptedName`](https://dwc.tdwg.org/list/#dwc_acceptedNameUsage):
#' Scientific name of the accepted taxon.
#' `scientificName` is the accepted name in the GBIF backbone.
#' - [`acceptedTaxonRank`](http://rs.tdwg.org/dwc/terms/taxonRank): Taxonomic
#' rank of the accepted taxon.
#' @examples
#' # Global Register of Introduced and Invasive Species - Sovereign Base Areas
#' # of Cyprus, Cyprus
#' get_taxa(22856)
get_taxa <- function(datasetKey) {
  # Call to Checklistbank API
  taxa_raw <- rcol::clb_usage_search(dataset = datasetKey, limit = Inf)$data

  # Clean and select relevant columns
  taxa <-
    taxa_raw |>
    # Keep only source taxa, not denormed higher classification taxa
    dplyr::filter(.data$origin == "source") |>
    dplyr::rename(
      taxonID = "id",
      verbatim_name = "label"
    ) |>
    dplyr::select("taxonID", "verbatim_name")

  # Match `verbatim_name` with COL to retrieve `taxonomicStatus`,
  # `acceptedKey`, `accepted` and `rank`
  labels <- dplyr::pull(taxa, "verbatim_name") |>
    unique() |>
    purrr::discard(is.na)

  match_backbone <-
    rcol::col_match_checklist(labels) |>
    dplyr::mutate(
      # First node in classification = accepted taxon when status is a synonym
      node_accepted = purrr::map(
        .data$classification, \(x) if (length(x) > 0) x[[1]] else NULL
      ),
      taxonomicStatus = .data$status,
      acceptedKey = dplyr::if_else(
        grepl("synonym", .data$taxonomicStatus),
        purrr::map_chr(.data$node_accepted, \(x) x$id %||% NA_character_),
        .data$usage_id
      ),
      acceptedName = dplyr::if_else(
        grepl("synonym", .data$taxonomicStatus),
        purrr::map_chr(.data$node_accepted, \(x) x$label %||% NA_character_),
        .data$label
      ),
      acceptedTaxonRank = dplyr::if_else(
        grepl("synonym", .data$taxonomicStatus),
        purrr::map_chr(.data$node_accepted, \(x) x$rank %||% NA_character_),
        .data$rank
      )
    ) |>
    dplyr::select(dplyr::any_of(c(
      "verbatim_name", "usage_id", "taxonomicStatus", "acceptedKey",
      "acceptedName", "acceptedTaxonRank"
    )))

  taxa |>
    dplyr::left_join(
      match_backbone,
      by = dplyr::join_by("verbatim_name")
    ) |>
    dplyr::rename(scientificName = "verbatim_name") |>
    dplyr::select(
      "usage_id", "taxonID", "scientificName", "taxonomicStatus",
      "acceptedKey", "acceptedName", "acceptedTaxonRank"
    ) |>
    dplyr::arrange(.data$taxonID) |>
    dplyr::as_tibble()
}
