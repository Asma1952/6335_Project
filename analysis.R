library(DBI)

con <- dbConnect(duckdb::duckdb(), "DS6335_clinic_project.duckdb")

# a: list the tables and count rows in each
print("a: tables")
tables <- dbListTables(con)
print(tables)

print("a: row counts")
for (t in tables) {
  n <- dbGetQuery(con, paste0("SELECT COUNT(*) AS n FROM ", t))
  print(paste(t, n$n))
}

# b: appointments by status, largest first
print("b: appointments by status")
print(dbGetQuery(con, "
  SELECT status, COUNT(*) AS n
  FROM appointments
  GROUP BY status
  ORDER BY n DESC
"))

# c: missed rate by clinic, Completed/Missed only (INNER JOINs)
print("c: missed rate by clinic")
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

# d: patients with no appointment records (LEFT JOIN + IS NULL)
print("d: patients with zero appointments (count)")
print(dbGetQuery(con, "
  SELECT COUNT(*) AS patients_with_no_appointments
  FROM patients p
  LEFT JOIN appointments a ON p.patient_id = a.patient_id
  WHERE a.appointment_id IS NULL
"))

print("d: patient_id list")
print(dbGetQuery(con, "
  SELECT p.patient_id
  FROM patients p
  LEFT JOIN appointments a ON p.patient_id = a.patient_id
  WHERE a.appointment_id IS NULL
  ORDER BY p.patient_id
"))

# e: clinics with no appointments (ANTI JOIN)
print("e: clinics with no appointments (ANTI JOIN)")
print(dbGetQuery(con, "
  SELECT c.clinic_id, c.clinic_name
  FROM clinics c
  ANTI JOIN appointments a ON c.clinic_id = a.clinic_id
"))

# e: same result with inputs swapped (RIGHT JOIN + IS NULL)
print("e: same result using RIGHT JOIN and IS NULL")
print(dbGetQuery(con, "
  SELECT c.clinic_id, c.clinic_name
  FROM appointments a
  RIGHT JOIN clinics c ON a.clinic_id = c.clinic_id
  WHERE a.appointment_id IS NULL
"))

# f: visit types with at least 100 Completed/Missed appointments (GROUP BY + HAVING)
print("f: visit_type groups with at least 100 Completed/Missed appointments")
print(dbGetQuery(con, "
  SELECT visit_type,
         COUNT(*) AS group_size,
         ROUND(SUM(CASE WHEN status = 'Missed' THEN 1.0 ELSE 0 END) / COUNT(*), 3) AS missed_rate
  FROM appointments
  WHERE status IN ('Completed', 'Missed')
  GROUP BY visit_type
  HAVING COUNT(*) >= 100
  ORDER BY group_size DESC
"))

# g: FULL OUTER JOIN of clinics and appointments, total rows and unmatched clinics
print("g: FULL OUTER JOIN total row count")
print(dbGetQuery(con, "
  SELECT COUNT(*) AS total_rows
  FROM clinics c
  FULL OUTER JOIN appointments a ON c.clinic_id = a.clinic_id
"))

print("g: unmatched clinic rows")
print(dbGetQuery(con, "
  SELECT c.clinic_id, c.clinic_name, a.appointment_id
  FROM clinics c
  FULL OUTER JOIN appointments a ON c.clinic_id = a.clinic_id
  WHERE a.appointment_id IS NULL
"))

# h: every clinic paired with every visit type (CROSS JOIN, 6 x 3 = 18 rows)
print("h: CROSS JOIN clinics x visit types")
print(dbGetQuery(con, "
  SELECT c.clinic_id, c.clinic_name, v.visit_type
  FROM clinics c
  CROSS JOIN (SELECT DISTINCT visit_type FROM appointments) v
  ORDER BY c.clinic_id, v.visit_type
"))

# Part C: separate action_log table; source tables are not modified
print("Part C: create action_log")
dbExecute(con, "DROP TABLE IF EXISTS action_log")
dbExecute(con, "
  CREATE TABLE IF NOT EXISTS action_log (
    log_id INTEGER,
    note VARCHAR DEFAULT 'Pending',
    priority INTEGER DEFAULT 1
  )
")

# Part C: row 3 uses both column defaults
print("Part C: INSERT INTO")
dbExecute(con, "INSERT INTO action_log VALUES (1, 'Check missing insurance', 2)")
dbExecute(con, "INSERT INTO action_log VALUES (2, 'Review clinic list', 3)")
dbExecute(con, "INSERT INTO action_log (log_id) VALUES (3)")
print(dbGetQuery(con, "SELECT * FROM action_log ORDER BY log_id"))

print("Part C: UPDATE")
dbExecute(con, "UPDATE action_log SET priority = 5 WHERE log_id = 2")
print(dbGetQuery(con, "SELECT * FROM action_log ORDER BY log_id"))

print("Part C: DELETE")
dbExecute(con, "DELETE FROM action_log WHERE log_id = 3")
print(dbGetQuery(con, "SELECT * FROM action_log ORDER BY log_id"))

# Part C: add, rename, and drop a column
print("Part C: ALTER TABLE ADD COLUMN")
dbExecute(con, "ALTER TABLE action_log ADD COLUMN owner VARCHAR")
print(dbGetQuery(con, "SELECT * FROM action_log ORDER BY log_id"))

print("Part C: ALTER TABLE RENAME COLUMN")
dbExecute(con, "ALTER TABLE action_log RENAME COLUMN owner TO assigned_to")
print(dbGetQuery(con, "SELECT * FROM action_log ORDER BY log_id"))

print("Part C: ALTER TABLE DROP COLUMN")
dbExecute(con, "ALTER TABLE action_log DROP COLUMN assigned_to")
print(dbGetQuery(con, "SELECT * FROM action_log ORDER BY log_id"))

# Part C: remove the table and confirm only the source tables remain
print("Part C: DROP TABLE")
dbExecute(con, "DROP TABLE IF EXISTS action_log")
print(dbListTables(con))

dbDisconnect(con, shutdown = TRUE)