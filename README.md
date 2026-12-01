# DS6335 Final Project: Missed Clinic Appointments

Individual project using SQL (DuckDB via R), statistical model formulation, and Git/GitHub.

## Files
- `Final_project_generate_data.R`: creates the DuckDB database
- `analysis.R`: runs all SQL queries (parts B and C)
- `report.pdf`: written report
- `.gitignore`: excludes `*.duckdb`, temporary files, and secrets

## How to reproduce
Install the required packages once:

    install.packages(c("DBI", "duckdb"))

From the project folder, in a fresh R session, run:

    source("Final_project_generate_data.R")
    source("analysis.R")

The first command creates `DS6335_clinic_project.duckdb`. The second connects to it and prints all results.
