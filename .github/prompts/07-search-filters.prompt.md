# Prompt 07 — Search Results and Filters

Implement search results and filter controls based on `docs/design_traveler.png` and the user design PDF.

Filters in the MVP: departure wilaya, destination (if included by product decision), date, trip duration, category, price range and availability/sorting. Keep the filter model typed and serializable; preserve local filter preferences on device only. Use a stable query state so applying/resetting filters updates the results consistently.

Do not create a remote preferences table or remote wilaya/category lookup. Use bundled reference catalogs. Implement loading, no results, failed request and stale cached result states. Add tests for filter combinations and reset behavior.
