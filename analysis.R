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

print("Task d: patients with zero appointments (count)")
print(dbGetQuery(con, "
  SELECT COUNT(*) AS patients_with_no_appointments
  FROM patients p
  LEFT JOIN appointments a ON p.patient_id = a.patient_id
  WHERE a.appointment_id IS NULL
"))

print("Task d: patient_id list")
print(dbGetQuery(con, "
  SELECT p.patient_id
  FROM patients p
  LEFT JOIN appointments a ON p.patient_id = a.patient_id
  WHERE a.appointment_id IS NULL
  ORDER BY p.patient_id
"))

print("Task e: clinics with no appointments (ANTI JOIN)")
print(dbGetQuery(con, "
  SELECT c.clinic_id, c.clinic_name
  FROM clinics c
  ANTI JOIN appointments a ON c.clinic_id = a.clinic_id
"))



print("Task f: visit_type groups with at least 100 Completed/Missed appointments")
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




print("Task g: FULL OUTER JOIN total row count")
print(dbGetQuery(con, "
  SELECT COUNT(*) AS total_rows
  FROM clinics c
  FULL OUTER JOIN appointments a ON c.clinic_id = a.clinic_id
"))

print("Task g: unmatched clinic rows")
print(dbGetQuery(con, "
  SELECT c.clinic_id, c.clinic_name, a.appointment_id
  FROM clinics c
  FULL OUTER JOIN appointments a ON c.clinic_id = a.clinic_id
  WHERE a.appointment_id IS NULL
"))


print("Task h: CROSS JOIN clinics x visit types")
print(dbGetQuery(con, "
  SELECT c.clinic_id, c.clinic_name, v.visit_type
  FROM clinics c
  CROSS JOIN (SELECT DISTINCT visit_type FROM appointments) v
  ORDER BY c.clinic_id, v.visit_type
"))