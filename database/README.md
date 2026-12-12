# Database files

## Fresh installation

Import `schema.sql`, then select the application database and import `seed.sql`. Alternatively, run the CLI installer with an administrator username and a password of at least 12 characters:

```powershell
C:/xampp/php/php.exe database/install.php admin "your-strong-administrator-password"
```

The installer uses the database configured in `.env`. The schema file still creates/selects `gbu_exam_operations` for manual local imports; the installer removes that selection header so a custom configured database remains selected.

- **schema.sql:** all 48 application tables, indexes and foreign keys, including UFM answer-copy serial records, academic progression and faculty attendance.
- **seed.sql:** 8 roles, 8 schools, 24 programmes, 90 batches, 680 course masters and 3,142 curriculum mappings. It includes all 588 courses and 2,876 mappings captured from the live academic catalogue on 12 December 2026, plus 92 historical baseline-only courses and 266 mappings. Historical-only batches add seven more cohorts. Existing records and edited curriculum metadata are preserved on repeated imports.
- **seed2.sql:** optional fictional demonstration records. It is not a production data export and is not required for the application or the December date sheet.

The seed contains no real students, staff, accounts, rooms, exams, attendance or seating records. No graduation year is invented for doctoral programmes with unspecified duration.

## Existing installations

Do not import the clean-install schema over existing tables. Use the relevant additive migrations:

- `soict-student-curriculum-2026.sql`: canonical programme codes DCS/UVL/PCA/PCD and known SOICT curricula; keeps UCF separate.
- `ict-december-2026.sql`: the earlier December timetable master-data setup.
- `academic-rollover.sql`, `faculty-portal.sql`, `attendance-ufm.sql` and the existing PHP upgrade utilities: the corresponding older-feature upgrades.

The student-specific reconciliation SQL contains actual roll identifiers and is intentionally kept outside the tracked baseline seed. In the current local database, the 204 source-CSV repairs and the remaining 99 confirmed UCF/PCD repairs have already been applied. All 2,858 directory records have programme and batch links. Do not re-import an already committed date sheet.

Generic PCS semester 3 and separate UCF semester 5/7 subject lists have not been supplied. ICS AIR/SE/DS grouping and the PhD alternative-paper choice still require actual enrolment information. Those academic decisions cannot be inferred from a complete database structure or seed.

## Full backup

Use a full backup to preserve the complete current database, including students, credentials, academic history, schedules, attendance and seating:

```powershell
./database/backup.ps1
# Or directly:
C:/xampp/php/php.exe database/backup.php
```

The utility reads the configured database and credentials, includes routines/triggers/events, checks the dump-completion marker, and stores the dump under `storage/backups`. Credentials are passed through the child environment rather than command-line arguments. Backup folders remain excluded from Git and denied direct web access by `storage/.htaccess`.

Restore a full backup into a separate database first when verifying recovery. Importing schema plus seed rebuilds the application structure and academic catalogue; it cannot recreate operational records without the backup.
