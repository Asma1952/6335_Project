library(DBI)

con <- dbConnect(duckdb::duckdb(), "DS6335_clinic_project.duckdb")

print("Task a: tables")
tables <- dbListTables(con)
print(tables)

print("Task a: row counts")
for (t in tables) {
  n <- dbGetQuery(con, paste0("SELECT COUNT(*) AS n FROM ", t))
  print(paste(t, n$n))
}

print("Task b: appointments by status")
print(dbGetQuery(con, "
  SELECT status, COUNT(*) AS n
  FROM appointments
  GROUP BY status
  ORDER BY n DESC
"))

print("Task c: missed rate by clinic")
print(dbGetQuery(con, "
  SELECT c.clinic_name,
         COUNT(*) AS eligible_appointments,
         SUM(CASE WHEN a.status = 'Missed' THEN 1 ELSE 0 END) AS missed,
         ROUND(SUM(CASE WHEN a.status = 'Missed' THEN 1.0 ELSE 0 END) / COUNT(*), 3) AS missed_rate
  FROM appointments a
  INNER JOIN patients p ON a.patient_id = p.patient_id
  INNER JOIN clinics c ON a.clinic_id = c.clinic_id
  WHERE a.status IN ('Completed', 'Missed')
  GROUP BY c.clinic_name
  ORDER BY missed_rate DESC
"))