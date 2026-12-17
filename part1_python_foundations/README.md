# Part 1 — Python foundations

AI-authored worked reference. The four input CSVs are the supplied synthetic FoodSafety Insights dataset for Riverton. Install Pandas from `requirements.txt` and run `Part_1.ipynb` from this folder with `data/` beside it. Start with a fresh runtime and run cells in order. Seed 42 is declared in the setup.

## Rules and audit

The loader verifies required columns and reads IDs and ZIP codes as text. Borough aliases consolidate spelling and spacing variants. Cuisine aliases and close matches resolve known variants and one-letter typos, with an Unknown bucket for blanks and unresolved names. ZIP+4 drops the extension and four-digit ZIPs regain a leading zero. Missing, invalid and all-zero ZIPs stay blank. The borough prefix check flagged 94 rows for review. Six date patterns are tried, and 1900-01-01 is a placeholder. Invalid permit dates remain missing.

A visit key combines establishment, date, and inspection type. Keep the first row for an ID and the first ID for a normalized visit key. This removes 444 repeated IDs, 190 same-visit duplicates, 55 placeholders and 11 establishment orphans. Remove the 703 citations whose parent visit is absent. Keep plausible integer scores from 0 to 150. Where every citation has known points, repair missing or invalid totals from the sum. There were 686 repairs and 244 disagreements with a plausible recorded score, which the policy retains. Pending grades map to Z, and blank grades remain missing in this part.

A band is 0–13, B is 14–27 and C is 28 or above. Closure and pre-permit status take priority in the inspection label. Remaining visits are unscored, high risk, elevated risk, watch or low risk. For example, a regular visit with score 10, no closure and two critical violations passes the A-band threshold but receives Watch. The resulting counts include 17,558 Low risk, 7,235 Elevated risk, 2,284 High risk, 1,747 Watch, 1,021 Closed, 1,887 Pre-permit, and 7 Unscored.

The mutable list holds visits, dictionaries hold named fields, and an immutable tuple identifies a visit. Mutable sets let the notebook find the intersection of closed and reopened businesses and the difference for uninspected or unreopened businesses. A nested dictionary groups grades by borough. Slicing selects ten citation codes after sorting. The shared counter handles repeated counting; the notebook checks that the labels sum to the retained visits. The scope example reads the global seed inside a function while a local variable stays inside it.
## Row count check

The inspection file started with 32,439 rows. Cleaning removed 444 repeated IDs, 190 duplicate visits, 55 placeholder rows, and 11 rows with no matching establishment. That left 31,739 inspections. A duplicate visit means the same establishment, date, and inspection type, even if the inspection IDs differ.
