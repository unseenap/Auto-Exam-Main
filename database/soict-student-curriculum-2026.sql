-- SOICT student CSV academic reconciliation, 12 December 2026.
-- Select the app database and run this file BEFORE the private student-repair SQL.
-- Preserves programme/batch IDs, existing curriculum metadata and student records.
-- Contains no student identifiers and no fabricated PCS/UCF subject assignments.
-- 01: canonical programme codes and December 2026 master data.
-- BEGIN SOICT CANONICAL PROGRAMME CODES
-- Student-roll identifiers are authoritative: UVL, PCA, PCD and DCS.
-- Rename in place, preserving programme IDs and every foreign-key reference.
-- A unique-key collision stops execution if both old and canonical records exist;
-- resolve that duplicate explicitly rather than guessing a destructive merge.
START TRANSACTION;
UPDATE programmes SET code=CASE code
 WHEN 'UEV' THEN 'UVL' WHEN 'MCA-AI' THEN 'PCA'
 WHEN 'MCA-DS' THEN 'PCD' WHEN 'PHD-ICT' THEN 'DCS' END
WHERE code IN ('UEV','MCA-AI','MCA-DS','PHD-ICT')
 AND school_id=(SELECT id FROM schools WHERE code='ICT');
UPDATE batches b JOIN programmes p ON p.id=b.programme_id
SET b.label=CASE
 WHEN p.code='UVL' AND b.label LIKE 'UEV %' THEN CONCAT('UVL',SUBSTRING(b.label,4))
 WHEN p.code='PCA' AND b.label LIKE 'MCA-AI %' THEN CONCAT('PCA',SUBSTRING(b.label,7))
 WHEN p.code='PCD' AND b.label LIKE 'MCA-DS %' THEN CONCAT('PCD',SUBSTRING(b.label,7))
 WHEN p.code='DCS' AND b.label LIKE 'PHD-ICT %' THEN CONCAT('DCS',SUBSTRING(b.label,8))
 ELSE b.label END
WHERE (p.code='UVL' AND b.label LIKE 'UEV %')
 OR (p.code='PCA' AND b.label LIKE 'MCA-AI %')
 OR (p.code='PCD' AND b.label LIKE 'MCA-DS %')
 OR (p.code='DCS' AND b.label LIKE 'PHD-ICT %');
COMMIT;
-- END SOICT CANONICAL PROGRAMME CODES

-- School of ICT: December 2026 academic master data for the dated CSV.
-- Select the application database before running this repeatable additive script.
-- Canonical upload: storage/datasets/ict-end-semester-december-2026.csv (314 rows).
-- Uses student-roll programme codes UVL, PCA, PCD and DCS.
-- Includes the user-confirmed UEA 2024-2028 semester-7 mapping and registration groups.
-- CS310's shared title is corrected to Computer Networks, as approved.
-- This file does not insert examinations, change students, or select an exam cycle.
-- Existing student placements must be assigned to their actual groups before seating.
-- Existing masters and curriculum metadata are retained except the explicit IEC/CS310 corrections.

SET NAMES utf8mb4;
START TRANSACTION;
DROP TEMPORARY TABLE IF EXISTS tmp_ict2026_rows;
DROP TEMPORARY TABLE IF EXISTS tmp_ict2026_programmes;
CREATE TEMPORARY TABLE tmp_ict2026_programmes (
 code VARCHAR(30) PRIMARY KEY, name VARCHAR(190) NOT NULL,
 level VARCHAR(30) NOT NULL, duration_semesters TINYINT UNSIGNED NULL
) ENGINE=InnoDB;
INSERT INTO tmp_ict2026_programmes(code,name,level,duration_semesters) VALUES
('UVL','B.Tech ECE VLSI Design and Embedded Systems','undergraduate',8),
('UEA','B.Tech ECE Artificial Intelligence and Machine Learning','undergraduate',8),
('PCA','Master of Computer Applications (Artificial Intelligence)','postgraduate',4),
('PCD','Master of Computer Applications (Data Science)','postgraduate',4),
('DCS','Ph.D Information and Communication Technology','doctoral',NULL);
-- The existing ICT school is used; no guessed numeric IDs.
INSERT INTO schools(code,name,short_name,status)
SELECT 'ICT','School of Information and Communication Technology','ICT','active'
WHERE NOT EXISTS (SELECT 1 FROM schools WHERE code='ICT');

-- Missing specialisations are created as unverified pending catalogue review.
-- This status is accepted by the date-sheet importer.
INSERT INTO programmes(school_id,code,name,level,duration_semesters,status)
SELECT s.id,n.code,n.name,n.level,n.duration_semesters,'unverified'
FROM tmp_ict2026_programmes n JOIN schools s ON s.code='ICT'
LEFT JOIN programmes p ON p.code=n.code WHERE p.id IS NULL;

-- The source explicitly includes semester 9 of the integrated ECE programme.
UPDATE programmes SET level='integrated',duration_semesters=GREATEST(COALESCE(duration_semesters,0),10)
WHERE code='IEC' AND school_id=(SELECT id FROM schools WHERE code='ICT');

CREATE TEMPORARY TABLE tmp_ict2026_rows (
 programme_code VARCHAR(30) NOT NULL, batch_label VARCHAR(80) NOT NULL,
 start_year SMALLINT UNSIGNED NOT NULL, end_year SMALLINT UNSIGNED NULL,
 semester TINYINT UNSIGNED NOT NULL, section VARCHAR(20) NOT NULL,
 course_code VARCHAR(40) NOT NULL, course_name VARCHAR(255) NOT NULL,
 course_level VARCHAR(2) NOT NULL, course_year TINYINT UNSIGNED NOT NULL
) ENGINE=InnoDB;
INSERT INTO tmp_ict2026_rows(programme_code,batch_label,start_year,end_year,semester,section,course_code,course_name,course_level,course_year) VALUES
('ICS','ICS 2026-2031',2026,2031,1,'ALL','ES101','Environmental Studies','UG',1),
('ICS','ICS 2026-2031',2026,2031,1,'ALL','EN101','English Proficiency','UG',1),
('ICS','ICS 2026-2031',2026,2031,1,'ALL','ICT101','Career Skills','UG',1),
('ICS','ICS 2026-2031',2026,2031,1,'ALL','MA111','Applied Mathematics-1','UG',1),
('ICS','ICS 2026-2031',2026,2031,1,'ALL','ECE101','Electronics and Electrical Engineering','UG',1),
('ICS','ICS 2026-2031',2026,2031,1,'ALL','CSE101','Problem Solving Using C','UG',1),
('ICS','ICS 2026-2031',2026,2031,1,'ALL','VACB001','Constitution of India','UG',1),
('UCS','UCS 2026-2030',2026,2030,1,'ALL','ES101','Environmental Studies','UG',1),
('UCS','UCS 2026-2030',2026,2030,1,'ALL','EN101','English Proficiency','UG',1),
('UCS','UCS 2026-2030',2026,2030,1,'ALL','ICT101','Career Skills','UG',1),
('UCS','UCS 2026-2030',2026,2030,1,'ALL','MA111','Applied Mathematics-1','UG',1),
('UCS','UCS 2026-2030',2026,2030,1,'ALL','ECE101','Electronics and Electrical Engineering','UG',1),
('UCS','UCS 2026-2030',2026,2030,1,'ALL','CSE101','Problem Solving Using C','UG',1),
('UCS','UCS 2026-2030',2026,2030,1,'ALL','VACB001','Constitution of India','UG',1),
('UAI','UAI 2026-2030',2026,2030,1,'ALL','PH102','Engineering Physics','UG',1),
('UAI','UAI 2026-2030',2026,2030,1,'ALL','ICT101','Career Skills','UG',1),
('UAI','UAI 2026-2030',2026,2030,1,'ALL','MA111','Applied Mathematics-1','UG',1),
('UAI','UAI 2026-2030',2026,2030,1,'ALL','ECE101','Electronics and Electrical Engineering','UG',1),
('UAI','UAI 2026-2030',2026,2030,1,'ALL','CAI101','Problem Solving Using C','UG',1),
('UAI','UAI 2026-2030',2026,2030,1,'ALL','PM111','Social and Emotional Well-being','UG',1),
('UCD','UCD 2026-2030',2026,2030,1,'ALL','ES101','Environmental Studies','UG',1),
('UCD','UCD 2026-2030',2026,2030,1,'ALL','EN101','English Proficiency','UG',1),
('UCD','UCD 2026-2030',2026,2030,1,'ALL','ICT101','Career Skills','UG',1),
('UCD','UCD 2026-2030',2026,2030,1,'ALL','MA111','Applied Mathematics-1','UG',1),
('UCD','UCD 2026-2030',2026,2030,1,'ALL','ECE101','Electronics and Electrical Engineering','UG',1),
('UCD','UCD 2026-2030',2026,2030,1,'ALL','CSE101','Problem Solving Using C','UG',1),
('UCD','UCD 2026-2030',2026,2030,1,'ALL','VACB001','Constitution of India','UG',1),
('UCC','UCC 2026-2030',2026,2030,1,'ALL','ES101','Environmental Studies','UG',1),
('UCC','UCC 2026-2030',2026,2030,1,'ALL','EN101','English Proficiency','UG',1),
('UCC','UCC 2026-2030',2026,2030,1,'ALL','ICT101','Career Skills','UG',1),
('UCC','UCC 2026-2030',2026,2030,1,'ALL','MA111','Applied Mathematics-1','UG',1),
('UCC','UCC 2026-2030',2026,2030,1,'ALL','ECE101','Electronics and Electrical Engineering','UG',1),
('UCC','UCC 2026-2030',2026,2030,1,'ALL','CSE101','Problem Solving Using C','UG',1),
('UCC','UCC 2026-2030',2026,2030,1,'ALL','VACB001','Constitution of India','UG',1),
('UCS','UCS 2025-2029',2025,2029,3,'ALL','CSE201','Scientific Computing with Python','UG',2),
('UCS','UCS 2025-2029',2025,2029,3,'ALL','CSE203','Data Structures','UG',2),
('UCS','UCS 2025-2029',2025,2029,3,'ALL','CSE209','Operating System','UG',2),
('UCS','UCS 2025-2029',2025,2029,3,'ALL','CSE205','Database Management System','UG',2),
('UCS','UCS 2025-2029',2025,2029,3,'ALL','CSE207','Computer Organization and Architecture','UG',2),
('UCS','UCS 2025-2029',2025,2029,3,'ALL','MB457','Organizational Behaviour','UG',2),
('ICS','ICS 2025-2030',2025,2030,3,'ALL','CSE201','Scientific Computing with Python','UG',2),
('ICS','ICS 2025-2030',2025,2030,3,'ALL','CSE203','Data Structures','UG',2),
('ICS','ICS 2025-2030',2025,2030,3,'ALL','CSE209','Operating System','UG',2),
('ICS','ICS 2025-2030',2025,2030,3,'ALL','CSE205','Database Management System','UG',2),
('ICS','ICS 2025-2030',2025,2030,3,'ALL','CSE207','Computer Organization and Architecture','UG',2),
('ICS','ICS 2025-2030',2025,2030,3,'ALL','MB609','Personal Financial Planning','UG',2),
('UCD','UCD 2025-2029',2025,2029,3,'ALL','CSE201','Scientific Computing with Python','UG',2),
('UCD','UCD 2025-2029',2025,2029,3,'ALL','CSE203','Data Structures','UG',2),
('UCD','UCD 2025-2029',2025,2029,3,'ALL','CSE209','Operating System','UG',2),
('UCD','UCD 2025-2029',2025,2029,3,'ALL','CSE205','Database Management System','UG',2),
('UCD','UCD 2025-2029',2025,2029,3,'ALL','CSE207','Computer Organization and Architecture','UG',2),
('UCD','UCD 2025-2029',2025,2029,3,'ALL','MB609','Personal Financial Planning','UG',2),
('UCC','UCC 2025-2029',2025,2029,3,'ALL','CSE201','Scientific Computing with Python','UG',2),
('UCC','UCC 2025-2029',2025,2029,3,'ALL','CSE203','Data Structures','UG',2),
('UCC','UCC 2025-2029',2025,2029,3,'ALL','CSE209','Operating System','UG',2),
('UCC','UCC 2025-2029',2025,2029,3,'ALL','CSE205','Database Management System','UG',2),
('UCC','UCC 2025-2029',2025,2029,3,'ALL','CSE207','Computer Organization and Architecture','UG',2),
('UCC','UCC 2025-2029',2025,2029,3,'ALL','MB609','Personal Financial Planning','UG',2),
('UAI','UAI 2025-2029',2025,2029,3,'ALL','CAI201','Scientific Computing with Python','UG',2),
('UAI','UAI 2025-2029',2025,2029,3,'ALL','CAI203','Data Structures','UG',2),
('UAI','UAI 2025-2029',2025,2029,3,'ALL','CAI209','Operating System','UG',2),
('UAI','UAI 2025-2029',2025,2029,3,'ALL','CAI207','Computer Networks','UG',2),
('UAI','UAI 2025-2029',2025,2029,3,'ALL','CAI205','Machine Learning','UG',2),
('UCS','UCS 2024-2028',2024,2028,5,'ALL','CS307','Python','UG',3),
('UCS','UCS 2024-2028',2024,2028,5,'ALL','CS317','Data Mining','UG',3),
('UCS','UCS 2024-2028',2024,2028,5,'ALL','CS303','Compiler Design','UG',3),
('UCS','UCS 2024-2028',2024,2028,5,'ALL','CS310','Computer Networks','UG',3),
('UCS','UCS 2024-2028',2024,2028,5,'ALL','CS305','Wireless Communication','UG',3),
('UCS','UCS 2024-2028',2024,2028,5,'ALL','CS327','Knowledge Engineering','UG',3),
('ICS','ICS 2024-2029',2024,2029,5,'ALL','CS307','Python','UG',3),
('ICS','ICS 2024-2029',2024,2029,5,'ALL','CS317','Data Mining','UG',3),
('ICS','ICS 2024-2029',2024,2029,5,'ALL','CS303','Compiler Design','UG',3),
('ICS','ICS 2024-2029',2024,2029,5,'ALL','CS310','Computer Networks','UG',3),
('ICS','ICS 2024-2029',2024,2029,5,'ALL','CS305','Wireless Communication','UG',3),
('ICS','ICS 2024-2029',2024,2029,5,'ALL','CS325','Graph Theory','UG',3),
('UAI','UAI 2024-2028',2024,2028,5,'ALL','AI301','Big Data Analytics','UG',3),
('UAI','UAI 2024-2028',2024,2028,5,'ALL','AI329','Data Mining','UG',3),
('UAI','UAI 2024-2028',2024,2028,5,'ALL','AI303','Compiler Design','UG',3),
('UAI','UAI 2024-2028',2024,2028,5,'ALL','AI307','Operational Information Security Management & Biometrics','UG',3),
('UAI','UAI 2024-2028',2024,2028,5,'ALL','AI309','Computer Graphics','UG',3),
('UAI','UAI 2024-2028',2024,2028,5,'ALL','AI305','Deep Learning and Reinforcement Learning','UG',3),
('UCM','UCM 2024-2028',2024,2028,5,'ALL','CM307','Big Data Analytics','UG',3),
('UCM','UCM 2024-2028',2024,2028,5,'ALL','CM315','Data Mining','UG',3),
('UCM','UCM 2024-2028',2024,2028,5,'ALL','CM301','Compiler Design','UG',3),
('UCM','UCM 2024-2028',2024,2028,5,'ALL','CM305','Analysis and Design of Algorithms','UG',3),
('UCM','UCM 2024-2028',2024,2028,5,'ALL','CM303','Soft Computing Techniques','UG',3),
('UCM','UCM 2024-2028',2024,2028,5,'ALL','CM309','Machine Learning','UG',3),
('UCD','UCD 2024-2028',2024,2028,5,'ALL','CD307','Big Data Analytics','UG',3),
('UCD','UCD 2024-2028',2024,2028,5,'ALL','CD301','Compiler Design','UG',3),
('UCD','UCD 2024-2028',2024,2028,5,'ALL','CD305','Analysis and Design of Algorithms','UG',3),
('UCD','UCD 2024-2028',2024,2028,5,'ALL','CD315','Data Science Life Cycle','UG',3),
('UCD','UCD 2024-2028',2024,2028,5,'ALL','CD303','Soft Computing Techniques','UG',3),
('UCD','UCD 2024-2028',2024,2028,5,'ALL','CD309','Machine Learning','UG',3),
('UCC','UCC 2024-2028',2024,2028,5,'ALL','CC307','Cryptography & Data Privacy','UG',3),
('UCC','UCC 2024-2028',2024,2028,5,'ALL','CC301','Compiler Design','UG',3),
('UCC','UCC 2024-2028',2024,2028,5,'ALL','CC305','Analysis and Design of Algorithms','UG',3),
('UCC','UCC 2024-2028',2024,2028,5,'ALL','CC319','Ethical Hacking','UG',3),
('UCC','UCC 2024-2028',2024,2028,5,'ALL','CC303','Soft Computing Techniques','UG',3),
('UCC','UCC 2024-2028',2024,2028,5,'ALL','CC309','Machine Learning','UG',3),
('UCS','UCS 2023-2027',2023,2027,7,'ALL','CS401','Internet of Things','UG',4),
('UCS','UCS 2023-2027',2023,2027,7,'ALL','MA402','Modeling and Simulation','UG',4),
('UCS','UCS 2023-2027',2023,2027,7,'ALL','CS403','Soft Computing Techniques','UG',4),
('UCS','UCS 2023-2027',2023,2027,7,'ALL','CS405','Machine Learning','UG',4),
('UCS','UCS 2023-2027',2023,2027,7,'ALL','CS417','Data Science Basics and Visualization','UG',4),
('UAI','UAI 2023-2027',2023,2027,7,'ALL','AI407','Natural Language Processing','UG',4),
('UAI','UAI 2023-2027',2023,2027,7,'ALL','AI403','Computational Intelligence','UG',4),
('UAI','UAI 2023-2027',2023,2027,7,'ALL','AI401','Parallel Processing and CUDA Programming','UG',4),
('UAI','UAI 2023-2027',2023,2027,7,'ALL','AI405','Robotics and Drones','UG',4),
('UAI','UAI 2023-2027',2023,2027,7,'ALL','AI411','Blockchain Technology','UG',4),
('ICS','ICS 2023-2028',2023,2028,7,'ALL','CS401','Internet of Things','UG',4),
('ICS','ICS 2023-2028',2023,2028,7,'ALL','MA402','Modeling and Simulation','UG',4),
('ICS','ICS 2023-2028',2023,2028,7,'ALL','CS403','Soft Computing Techniques','UG',4),
('ICS','ICS 2023-2028',2023,2028,7,'ALL','CS405','Machine Learning','UG',4),
('ICS','ICS 2023-2028',2023,2028,7,'ALL','CS407','Pattern Recognition','UG',4),
('UCC','UCC 2023-2027',2023,2027,7,'ALL','CC425','Access Control and Identity Management','UG',4),
('UCC','UCC 2023-2027',2023,2027,7,'ALL','CC411','Operating Systems Security','UG',4),
('UCC','UCC 2023-2027',2023,2027,7,'ALL','CC401','Parallel Processing and CUDA Programming','UG',4),
('UCC','UCC 2023-2027',2023,2027,7,'ALL','CC405','AI Enabled Cyber Security','UG',4),
('UCC','UCC 2023-2027',2023,2027,7,'ALL','CC403','Blockchain Technology','UG',4),
('UCD','UCD 2023-2027',2023,2027,7,'ALL','CD425','Social Media Analytics and Techniques','UG',4),
('UCD','UCD 2023-2027',2023,2027,7,'ALL','CD405','Data Analytics using R','UG',4),
('UCD','UCD 2023-2027',2023,2027,7,'ALL','CD401','Parallel Processing and CUDA Programming','UG',4),
('UCD','UCD 2023-2027',2023,2027,7,'ALL','CD403','Cryptography and Network Security','UG',4),
('UCD','UCD 2023-2027',2023,2027,7,'ALL','CD407','Business Intelligence','UG',4),
('UCM','UCM 2023-2027',2023,2027,7,'ALL','CM415','Internet of Things','UG',4),
('UCM','UCM 2023-2027',2023,2027,7,'ALL','CM401','Parallel Processing and CUDA Programming','UG',4),
('UCM','UCM 2023-2027',2023,2027,7,'ALL','CM425','Machine Intelligence for Medical Image Analysis','UG',4),
('UCM','UCM 2023-2027',2023,2027,7,'ALL','CM403','Data Visualization','UG',4),
('UCM','UCM 2023-2027',2023,2027,7,'ALL','CM405','Applied Machine Learning','UG',4),
('PAI','PAI 2026-2028',2026,2028,1,'ALL','CS527','Python Programming','PG',1),
('PAI','PAI 2026-2028',2026,2028,1,'ALL','ES415','Energy and Environment','PG',1),
('PAI','PAI 2026-2028',2026,2028,1,'ALL','CS523','Advanced Data Structure and Algorithm','PG',1),
('PAI','PAI 2026-2028',2026,2028,1,'ALL','CS521','Advanced Database Management Systems','PG',1),
('PAI','PAI 2026-2028',2026,2028,1,'ALL','CS525','Research Techniques in ICT','PG',1),
('PDS','PDS 2026-2028',2026,2028,1,'ALL','CS527','Python Programming','PG',1),
('PDS','PDS 2026-2028',2026,2028,1,'ALL','ES415','Energy and Environment','PG',1),
('PDS','PDS 2026-2028',2026,2028,1,'ALL','CS523','Advanced Data Structure and Algorithm','PG',1),
('PDS','PDS 2026-2028',2026,2028,1,'ALL','CS521','Advanced Database Management Systems','PG',1),
('PDS','PDS 2026-2028',2026,2028,1,'ALL','CS525','Research Techniques in ICT','PG',1),
('PSE','PSE 2026-2028',2026,2028,1,'ALL','CS527','Python Programming','PG',1),
('PSE','PSE 2026-2028',2026,2028,1,'ALL','ES415','Energy and Environment','PG',1),
('PSE','PSE 2026-2028',2026,2028,1,'ALL','CS523','Advanced Data Structure and Algorithm','PG',1),
('PSE','PSE 2026-2028',2026,2028,1,'ALL','CS521','Advanced Database Management Systems','PG',1),
('PSE','PSE 2026-2028',2026,2028,1,'ALL','CS525','Research Techniques in ICT','PG',1),
('PAI','PAI 2025-2027',2025,2027,3,'ALL','CA623','Generative AI','PG',2),
('PAI','PAI 2025-2027',2025,2027,3,'ALL','CA635','Agentic AI','PG',2),
('PAI','PAI 2025-2027',2025,2027,3,'ALL','CA639','Introduction to Large Language Models','PG',2),
('PAI','PAI 2025-2027',2025,2027,3,'ALL','CS621','Cloud and Edge Computing','PG',2),
('ICS','ICS 2022-2027',2022,2027,9,'AIR','CA623','Generative AI','PG',5),
('ICS','ICS 2022-2027',2022,2027,9,'AIR','CA635','Agentic AI','PG',5),
('ICS','ICS 2022-2027',2022,2027,9,'AIR','CA639','Introduction to Large Language Models','PG',5),
('ICS','ICS 2022-2027',2022,2027,9,'AIR','CS621','Cloud and Edge Computing','PG',5),
('PSE','PSE 2025-2027',2025,2027,3,'ALL','CS623','AI Methods for Software Engineering','PG',2),
('PSE','PSE 2025-2027',2025,2027,3,'ALL','CS635','Advanced Software Testing','PG',2),
('PSE','PSE 2025-2027',2025,2027,3,'ALL','CS649','Software Maintenance','PG',2),
('PSE','PSE 2025-2027',2025,2027,3,'ALL','CS621','Cloud and Edge Computing','PG',2),
('ICS','ICS 2022-2027',2022,2027,9,'SE','CS623','AI Methods for Software Engineering','PG',5),
('ICS','ICS 2022-2027',2022,2027,9,'SE','CS635','Advanced Software Testing','PG',5),
('ICS','ICS 2022-2027',2022,2027,9,'SE','CS649','Software Maintenance','PG',5),
('ICS','ICS 2022-2027',2022,2027,9,'SE','CS621','Cloud and Edge Computing','PG',5),
('PDS','PDS 2025-2027',2025,2027,3,'ALL','CD623','Big Data Analytics','PG',2),
('PDS','PDS 2025-2027',2025,2027,3,'ALL','CD635','Agentic AI','PG',2),
('PDS','PDS 2025-2027',2025,2027,3,'ALL','CD649','Data Security','PG',2),
('PDS','PDS 2025-2027',2025,2027,3,'ALL','CS621','Cloud and Edge Computing','PG',2),
('ICS','ICS 2022-2027',2022,2027,9,'DS','CD623','Big Data Analytics','PG',5),
('ICS','ICS 2022-2027',2022,2027,9,'DS','CD635','Agentic AI','PG',5),
('ICS','ICS 2022-2027',2022,2027,9,'DS','CD649','Data Security','PG',5),
('ICS','ICS 2022-2027',2022,2027,9,'DS','CS621','Cloud and Edge Computing','PG',5),
('DCS','DCS 2025',2025,NULL,1,'ALL','RPE601','Research Publication and Ethics','PG',1),
('DCS','DCS 2025',2025,NULL,1,'ALL','RI760','Research Methodologies','PG',1),
('DCS','DCS 2025',2025,NULL,1,'CS701','CS701','Artificial Intelligence Techniques','PG',1),
('DCS','DCS 2025',2025,NULL,1,'CS703','CS703','Sensor Network & IoT','PG',1),
('UEC','UEC 2026-2030',2026,2030,1,'ALL','ES101','Environmental Studies','UG',1),
('UEC','UEC 2026-2030',2026,2030,1,'ALL','EN101','English Proficiency','UG',1),
('UEC','UEC 2026-2030',2026,2030,1,'ALL','ICT101','Career Skills','UG',1),
('UEC','UEC 2026-2030',2026,2030,1,'ALL','MA111','Applied Mathematics-1','UG',1),
('UEC','UEC 2026-2030',2026,2030,1,'ALL','ECE101','Electronics and Electrical Engineering','UG',1),
('UEC','UEC 2026-2030',2026,2030,1,'ALL','CSE101','Problem Solving Using C','UG',1),
('UEC','UEC 2026-2030',2026,2030,1,'ALL','PM111','Social and Emotional Well-being','UG',1),
('UEC','UEC 2025-2029',2025,2029,3,'ALL','ECE201','Electronic Devices and Circuits','UG',2),
('UEC','UEC 2025-2029',2025,2029,3,'ALL','PM211','Myths and Facts in Mental Health','UG',2),
('UEC','UEC 2025-2029',2025,2029,3,'ALL','EE203','Electrical Engineering Materials & Nano','UG',2),
('UEC','UEC 2025-2029',2025,2029,3,'ALL','ECE205','Signals and Systems','UG',2),
('UEC','UEC 2025-2029',2025,2029,3,'ALL','ECE121','Emerging trends in ICT','UG',2),
('UEC','UEC 2025-2029',2025,2029,3,'ALL','ECE207','Network Theory','UG',2),
('UEC','UEC 2025-2029',2025,2029,3,'ALL','ECE203','Electromagnetic Waves','UG',2),
('UEC','UEC 2024-2028',2024,2028,5,'ALL','EC321','Digital Logic Design','UG',3),
('UEC','UEC 2024-2028',2024,2028,5,'ALL','EC323','Digital Communication','UG',3),
('UEC','UEC 2024-2028',2024,2028,5,'ALL','EC325','Antenna & Wave Propagation','UG',3),
('UEC','UEC 2024-2028',2024,2028,5,'ALL','EC327','Control System','UG',3),
('UEC','UEC 2024-2028',2024,2028,5,'ALL','EC343','Electronic Instrumentation and Measurements','UG',3),
('UEC','UEC 2023-2027',2023,2027,7,'ALL','EC455','Mobile Communication','UG',4),
('UEC','UEC 2023-2027',2023,2027,7,'ALL','EC423','Fiber Optic Communication','UG',4),
('UEC','UEC 2023-2027',2023,2027,7,'ALL','EC425','VLSI Design','UG',4),
('UEC','UEC 2023-2027',2023,2027,7,'ALL','EC421','Wireless Communication','UG',4),
('UEC','UEC 2023-2027',2023,2027,7,'ALL','EC441','Electronic Switching Systems','UG',4),
('UVL','UVL 2026-2030',2026,2030,1,'ALL','ES101','Environmental Studies','UG',1),
('UVL','UVL 2026-2030',2026,2030,1,'ALL','EN101','English Proficiency','UG',1),
('UVL','UVL 2026-2030',2026,2030,1,'ALL','ICT101','Career Skills','UG',1),
('UVL','UVL 2026-2030',2026,2030,1,'ALL','MA111','Applied Mathematics-1','UG',1),
('UVL','UVL 2026-2030',2026,2030,1,'ALL','ECE101','Electronics and Electrical Engineering','UG',1),
('UVL','UVL 2026-2030',2026,2030,1,'ALL','CSE101','Problem Solving Using C','UG',1),
('UVL','UVL 2026-2030',2026,2030,1,'ALL','PM111','Social and Emotional Well-being','UG',1),
('UVL','UVL 2025-2029',2025,2029,3,'ALL','ECE201','Electronic Devices and Circuits','UG',2),
('UVL','UVL 2025-2029',2025,2029,3,'ALL','PM211','Myths and Facts in Mental Health','UG',2),
('UVL','UVL 2025-2029',2025,2029,3,'ALL','EE203','Electrical Engineering Materials & Nano','UG',2),
('UVL','UVL 2025-2029',2025,2029,3,'ALL','ECE205','Signals and Systems','UG',2),
('UVL','UVL 2025-2029',2025,2029,3,'ALL','ECE121','Emerging trends in ICT','UG',2),
('UVL','UVL 2025-2029',2025,2029,3,'ALL','ECE207','Network Theory','UG',2),
('UVL','UVL 2025-2029',2025,2029,3,'ALL','ECE203','Electromagnetic Waves','UG',2),
('UVL','UVL 2024-2028',2024,2028,5,'ALL','EV301','Digital IC Design','UG',3),
('UVL','UVL 2024-2028',2024,2028,5,'ALL','EV303','Embedded Systems','UG',3),
('UVL','UVL 2024-2028',2024,2028,5,'ALL','EV317','PCB design and Manufacturing','UG',3),
('UVL','UVL 2024-2028',2024,2028,5,'ALL','OE329','Machine Learning','UG',3),
('UVL','UVL 2024-2028',2024,2028,5,'ALL','EV319','Digital Signal Processing','UG',3),
('UVL','UVL 2024-2028',2024,2028,5,'ALL','VA303','Critical and Creative Thinking Skills','UG',3),
('IEC','IEC 2022-2027',2022,2027,9,'ALL','EC633','Low Power VLSI Design','PG',5),
('IEC','IEC 2022-2027',2022,2027,9,'ALL','EC665','VLSI ASIC Design','PG',5),
('IEC','IEC 2022-2027',2022,2027,9,'ALL','EC675','Mixed Signal VLSI Design','PG',5),
('IEC','IEC 2022-2027',2022,2027,9,'ALL','EC673','VLSI-Reliability Engineering','PG',5),
('UEA','UEA 2026-2030',2026,2030,1,'ALL','ES101','Environmental Studies','UG',1),
('UEA','UEA 2026-2030',2026,2030,1,'ALL','EN101','English Proficiency','UG',1),
('UEA','UEA 2026-2030',2026,2030,1,'ALL','ICT101','Career Skills','UG',1),
('UEA','UEA 2026-2030',2026,2030,1,'ALL','MA111','Applied Mathematics-1','UG',1),
('UEA','UEA 2026-2030',2026,2030,1,'ALL','ECE101','Electronics and Electrical Engineering','UG',1),
('UEA','UEA 2026-2030',2026,2030,1,'ALL','CSE101','Problem Solving Using C','UG',1),
('UEA','UEA 2026-2030',2026,2030,1,'ALL','PM111','Social and Emotional Well-being','UG',1),
('UEA','UEA 2025-2029',2025,2029,3,'ALL','ECE201','Electronic Devices and Circuits','UG',2),
('UEA','UEA 2025-2029',2025,2029,3,'ALL','PM211','Myths and Facts in Mental Health','UG',2),
('UEA','UEA 2025-2029',2025,2029,3,'ALL','EE203','Electrical Engineering Materials & Nano','UG',2),
('UEA','UEA 2025-2029',2025,2029,3,'ALL','ECE205','Signals and Systems','UG',2),
('UEA','UEA 2025-2029',2025,2029,3,'ALL','ECE121','Emerging trends in ICT','UG',2),
('UEA','UEA 2025-2029',2025,2029,3,'ALL','ECE207','Network Theory','UG',2),
('UEA','UEA 2025-2029',2025,2029,3,'ALL','ECE203','Electromagnetic Waves','UG',2),
('UEA','UEA 2024-2028',2024,2028,5,'ALL','EA307','Microprocessor and Microcontroller','UG',3),
('UEA','UEA 2024-2028',2024,2028,5,'ALL','EA323','Introduction to Robotics','UG',3),
('UEA','UEA 2024-2028',2024,2028,5,'ALL','EA303','Digital Signal Processing','UG',3),
('UEA','UEA 2024-2028',2024,2028,5,'ALL','EA301','Control Systems','UG',3),
('UEA','UEA 2024-2028',2024,2028,5,'ALL','EA305','Deep Learning','UG',3),
('UEA','UEA 2024-2028',2024,2028,7,'ALL','EA407','Hybrid Soft Computing Model','UG',4),
('UEA','UEA 2024-2028',2024,2028,7,'ALL','EA403','Multimodal Data Processing','UG',4),
('UEA','UEA 2024-2028',2024,2028,7,'ALL','EA405','AI Models and Pattern Recognition','UG',4),
('UEA','UEA 2024-2028',2024,2028,7,'ALL','EA401','Wireless Technologies','UG',4),
('UEA','UEA 2024-2028',2024,2028,7,'ALL','EA421','Reliability Engineering','UG',4),
('UIT','UIT 2026-2030',2026,2030,1,'ALL','ES101','Environmental Studies','UG',1),
('UIT','UIT 2026-2030',2026,2030,1,'ALL','EN101','English Proficiency','UG',1),
('UIT','UIT 2026-2030',2026,2030,1,'ALL','ICT101','Career Skills','UG',1),
('UIT','UIT 2026-2030',2026,2030,1,'ALL','MA111','Applied Mathematics-1','UG',1),
('UIT','UIT 2026-2030',2026,2030,1,'ALL','ECE101','Electronics and Electrical Engineering','UG',1),
('UIT','UIT 2026-2030',2026,2030,1,'ALL','BIT101','Problem Solving Using C','UG',1),
('UIT','UIT 2026-2030',2026,2030,1,'ALL','PM111','Social and Emotional Well-being','UG',1),
('UIT','UIT 2025-2029',2025,2029,3,'ALL','BIT201','Web Technology','UG',2),
('UIT','UIT 2025-2029',2025,2029,3,'ALL','BIT203','Data Structures','UG',2),
('UIT','UIT 2025-2029',2025,2029,3,'ALL','PM211','Myths and Facts in Mental Health','UG',2),
('UIT','UIT 2025-2029',2025,2029,3,'ALL','BIT209','Artificial Intelligence','UG',2),
('UIT','UIT 2025-2029',2025,2029,3,'ALL','BIT205','Database Management System','UG',2),
('UIT','UIT 2025-2029',2025,2029,3,'ALL','BIT207','Computer Organization and Architecture','UG',2),
('UIT','UIT 2024-2028',2024,2028,5,'ALL','IT301','Theory of Automata','UG',3),
('UIT','UIT 2024-2028',2024,2028,5,'ALL','IT307','Soft Computing Techniques','UG',3),
('UIT','UIT 2024-2028',2024,2028,5,'ALL','IT305','Compiler Design','UG',3),
('UIT','UIT 2024-2028',2024,2028,5,'ALL','IT303','Computer Networks','UG',3),
('UIT','UIT 2024-2028',2024,2028,5,'ALL','IT321','Information Retrieval System','UG',3),
('UIT','UIT 2024-2028',2024,2028,5,'ALL','IT311','Advanced Communication Systems','UG',3),
('UIT','UIT 2023-2027',2023,2027,7,'ALL','IT401','Sensor Networks and IOT','UG',4),
('UIT','UIT 2023-2027',2023,2027,7,'ALL','IT405','Big Data Analytics','UG',4),
('UIT','UIT 2023-2027',2023,2027,7,'ALL','MA402','Modeling and Simulation','UG',4),
('UIT','UIT 2023-2027',2023,2027,7,'ALL','IT409','Mobile Computing','UG',4),
('UIT','UIT 2023-2027',2023,2027,7,'ALL','IT403','Management Information System','UG',4),
('UCA','UCA 2026-2029',2026,2029,1,'ALL','BCA101','Computer Fundamentals and Programming in C','UG',1),
('UCA','UCA 2026-2029',2026,2029,1,'ALL','EN101','English Proficiency','UG',1),
('UCA','UCA 2026-2029',2026,2029,1,'ALL','ICT101','Career Skills','UG',1),
('UCA','UCA 2026-2029',2026,2029,1,'ALL','MA151','Mathematical Foundation of Computer Science-I','UG',1),
('UCA','UCA 2026-2029',2026,2029,1,'ALL','BCA103','Introduction to Artificial Intelligence','UG',1),
('UCA','UCA 2026-2029',2026,2029,1,'ALL','PM111','Social and Emotional Well-being','UG',1),
('UCA','UCA 2026-2029',2026,2029,1,'ALL','BCA105','Digital Electronics','UG',1),
('UCA','UCA 2025-2028',2025,2028,3,'ALL','BCA203','Fundamental of Python Programming','UG',2),
('UCA','UCA 2025-2028',2025,2028,3,'ALL','PM211','Myths and Facts in Mental Health','UG',2),
('UCA','UCA 2025-2028',2025,2028,3,'ALL','BCA205','Object Oriented Programming Using C++','UG',2),
('UCA','UCA 2025-2028',2025,2028,3,'ALL','BCA201','Operating System','UG',2),
('UCA','UCA 2025-2028',2025,2028,3,'ALL','BCA207','M-Commerce','UG',2),
('UCA','UCA 2024-2027',2024,2027,5,'ALL','BCA301','PHP','UG',3),
('UCA','UCA 2024-2027',2024,2027,5,'ALL','BCA319','Introduction to Multimedia System','UG',3),
('UCA','UCA 2024-2027',2024,2027,5,'ALL','BCA303','Introduction to Compiler Design','UG',3),
('UCA','UCA 2024-2027',2024,2027,5,'ALL','BCA307','Computer Networks Fundamentals','UG',3),
('UCA','UCA 2024-2027',2024,2027,5,'ALL','BCA315','Fundamental of Cyber Security','UG',3),
('UCA','UCA 2024-2027',2024,2027,5,'ALL','BCA305','Basics of Computer Graphics','UG',3),
('PCA','PCA 2026-2028',2026,2028,1,'ALL','MCB003','Introduction to Internet Technology','PG',1),
('PCA','PCA 2026-2028',2026,2028,1,'ALL','MCA103','Python Programming','PG',1),
('PCA','PCA 2026-2028',2026,2028,1,'ALL','MCA107','Software Engineering','PG',1),
('PCA','PCA 2026-2028',2026,2028,1,'ALL','MCA105','Discrete Mathematics','PG',1),
('PCA','PCA 2026-2028',2026,2028,1,'ALL','MCB007','Mathematical Foundation of Computer Science-I','PG',1),
('PCA','PCA 2026-2028',2026,2028,1,'ALL','MCA101','Object Oriented Programming','PG',1),
('PCA','PCA 2026-2028',2026,2028,1,'ALL','MCB001','Computer Fundamental and Programming','PG',1),
('PCA','PCA 2026-2028',2026,2028,1,'ALL','MCB005','Fundamental of Operating Systems','PG',1),
('PCA','PCA 2026-2028',2026,2028,1,'ALL','MAI101','Artificial Intelligence','PG',1),
('PCD','PCD 2026-2028',2026,2028,1,'ALL','MCB003','Introduction to Internet Technology','PG',1),
('PCD','PCD 2026-2028',2026,2028,1,'ALL','MCA103','Python Programming','PG',1),
('PCD','PCD 2026-2028',2026,2028,1,'ALL','MCA107','Software Engineering','PG',1),
('PCD','PCD 2026-2028',2026,2028,1,'ALL','MCA105','Discrete Mathematics','PG',1),
('PCD','PCD 2026-2028',2026,2028,1,'ALL','MCB007','Mathematical Foundation of Computer Science-I','PG',1),
('PCD','PCD 2026-2028',2026,2028,1,'ALL','MCA101','Object Oriented Programming','PG',1),
('PCD','PCD 2026-2028',2026,2028,1,'ALL','MCB001','Computer Fundamental and Programming','PG',1),
('PCD','PCD 2026-2028',2026,2028,1,'ALL','MCB005','Fundamental of Operating Systems','PG',1),
('PCD','PCD 2026-2028',2026,2028,1,'ALL','MDS101','Data Science','PG',1),
('PCA','PCA 2025-2027',2025,2027,3,'ALL','MAI201','Deep Learning','PG',2),
('PCA','PCA 2025-2027',2025,2027,3,'ALL','MCA201','Compiler Design','PG',2),
('PCA','PCA 2025-2027',2025,2027,3,'ALL','MAI203','Agentic AI','PG',2),
('PCA','PCA 2025-2027',2025,2027,3,'ALL','MAI205','Expert System Design','PG',2),
('PCA','PCA 2025-2027',2025,2027,3,'ALL','MAI215','Prompt Engineering','PG',2),
('PCD','PCD 2025-2027',2025,2027,3,'ALL','MDS201','Data Engineering','PG',2),
('PCD','PCD 2025-2027',2025,2027,3,'ALL','MCA201','Compiler Design','PG',2),
('PCD','PCD 2025-2027',2025,2027,3,'ALL','MDS203','R Programming','PG',2),
('PCD','PCD 2025-2027',2025,2027,3,'ALL','MDS205','Data Privacy and Security','PG',2),
('PCD','PCD 2025-2027',2025,2027,3,'ALL','MDS213','Information Retrieval Systems','PG',2);
-- Add all missing batches exactly as referenced in the corrected CSV.
INSERT INTO batches(programme_id,label,start_year,end_year,status)
SELECT DISTINCT p.id,r.batch_label,r.start_year,r.end_year,'active'
FROM tmp_ict2026_rows r JOIN programmes p ON p.code=r.programme_code
LEFT JOIN batches b ON b.programme_id=p.id AND b.label=r.batch_label
WHERE b.id IS NULL;

-- Existing global course titles are preserved, except the user-approved CS310 correction.
INSERT INTO courses(code,name,status)
SELECT DISTINCT r.course_code,r.course_name,'active' FROM tmp_ict2026_rows r
LEFT JOIN courses c ON c.code=r.course_code WHERE c.id IS NULL;
UPDATE courses SET name='Computer Networks' WHERE code='CS310';

-- There is no separate semester master table. The semester belongs to each curriculum mapping.
-- Credits were not supplied in the PDF. Existing credits/priority/durations are preserved;
-- new mappings receive the application defaults, with UG/PG and course year set explicitly.
INSERT INTO programme_courses(programme_id,batch_id,course_id,semester,section,category,course_level,course_year)
SELECT DISTINCT p.id,b.id,c.id,r.semester,r.section,'core',r.course_level,r.course_year
FROM tmp_ict2026_rows r
JOIN programmes p ON p.code=r.programme_code
JOIN batches b ON b.programme_id=p.id AND b.label=r.batch_label
JOIN courses c ON c.code=r.course_code
LEFT JOIN programme_courses pc ON pc.programme_id=p.id AND pc.batch_id=b.id
 AND pc.course_id=c.id AND pc.semester=r.semester AND pc.section=r.section
WHERE pc.id IS NULL;

COMMIT;
DROP TEMPORARY TABLE tmp_ict2026_rows;
DROP TEMPORARY TABLE tmp_ict2026_programmes;

-- BEGIN SOICT STUDENT COHORT CURRICULA
-- 28 requested batch-specific mappings from the December timetable, plus four
-- PhD coursework mappings for the student's 2026 admission cohort.
-- PCS remains generic PCS; UCF remains a separate programme. Their subject lists
-- were not supplied in the timetable and are deliberately NOT invented.
START TRANSACTION;
INSERT INTO programmes(school_id,code,name,level,duration_semesters,status)
SELECT id,'UCF','B.Tech Computer Science and Engineering (UCF)','undergraduate',8,'unverified'
FROM schools WHERE code='ICT'
 AND NOT EXISTS(SELECT 1 FROM programmes WHERE code='UCF');
INSERT INTO batches(programme_id,label,start_year,end_year,status)
SELECT p.id,'UCF 2022-2026',2022,2026,'active' FROM programmes p WHERE p.code='UCF'
 AND NOT EXISTS(SELECT 1 FROM batches b WHERE b.programme_id=p.id AND b.label='UCF 2022-2026');
DROP TEMPORARY TABLE IF EXISTS tmp_soict_student_curriculum;
CREATE TEMPORARY TABLE tmp_soict_student_curriculum (
 programme_code VARCHAR(30),batch_label VARCHAR(80),start_year SMALLINT,end_year SMALLINT NULL,
 semester TINYINT,section VARCHAR(20),course_code VARCHAR(40),course_name VARCHAR(255),
 course_level VARCHAR(2),course_year TINYINT
) ENGINE=InnoDB;
INSERT INTO tmp_soict_student_curriculum VALUES
('UEA','UEA 2023-2027',2023,2027,7,'ALL','EA407','Hybrid Soft Computing Model','UG',4),
('UEA','UEA 2023-2027',2023,2027,7,'ALL','EA403','Multimodal Data Processing','UG',4),
('UEA','UEA 2023-2027',2023,2027,7,'ALL','EA405','AI Models and Pattern Recognition','UG',4),
('UEA','UEA 2023-2027',2023,2027,7,'ALL','EA401','Wireless Technologies','UG',4),
('UEA','UEA 2023-2027',2023,2027,7,'ALL','EA421','Reliability Engineering','UG',4),
('UEA','UEA 2024-2028',2024,2028,3,'ALL','ECE201','Electronic Devices and Circuits','UG',2),
('UEA','UEA 2024-2028',2024,2028,3,'ALL','PM211','Myths and Facts in Mental Health','UG',2),
('UEA','UEA 2024-2028',2024,2028,3,'ALL','EE203','Electrical Engineering Materials & Nano','UG',2),
('UEA','UEA 2024-2028',2024,2028,3,'ALL','ECE205','Signals and Systems','UG',2),
('UEA','UEA 2024-2028',2024,2028,3,'ALL','ECE121','Emerging trends in ICT','UG',2),
('UEA','UEA 2024-2028',2024,2028,3,'ALL','ECE207','Network Theory','UG',2),
('UEA','UEA 2024-2028',2024,2028,3,'ALL','ECE203','Electromagnetic Waves','UG',2),
('UEC','UEC 2022-2026',2022,2026,7,'ALL','EC455','Mobile Communication','UG',4),
('UEC','UEC 2022-2026',2022,2026,7,'ALL','EC423','Fiber Optic Communication','UG',4),
('UEC','UEC 2022-2026',2022,2026,7,'ALL','EC425','VLSI Design','UG',4),
('UEC','UEC 2022-2026',2022,2026,7,'ALL','EC421','Wireless Communication','UG',4),
('UEC','UEC 2022-2026',2022,2026,7,'ALL','EC441','Electronic Switching Systems','UG',4),
('UEC','UEC 2023-2027',2023,2027,5,'ALL','EC321','Digital Logic Design','UG',3),
('UEC','UEC 2023-2027',2023,2027,5,'ALL','EC323','Digital Communication','UG',3),
('UEC','UEC 2023-2027',2023,2027,5,'ALL','EC325','Antenna & Wave Propagation','UG',3),
('UEC','UEC 2023-2027',2023,2027,5,'ALL','EC327','Control System','UG',3),
('UEC','UEC 2023-2027',2023,2027,5,'ALL','EC343','Electronic Instrumentation and Measurements','UG',3),
('UCA','UCA 2023-2026',2023,2026,5,'ALL','BCA301','PHP','UG',3),
('UCA','UCA 2023-2026',2023,2026,5,'ALL','BCA319','Introduction to Multimedia System','UG',3),
('UCA','UCA 2023-2026',2023,2026,5,'ALL','BCA303','Introduction to Compiler Design','UG',3),
('UCA','UCA 2023-2026',2023,2026,5,'ALL','BCA307','Computer Networks Fundamentals','UG',3),
('UCA','UCA 2023-2026',2023,2026,5,'ALL','BCA315','Fundamental of Cyber Security','UG',3),
('UCA','UCA 2023-2026',2023,2026,5,'ALL','BCA305','Basics of Computer Graphics','UG',3),
('DCS','DCS 2026',2026,NULL,1,'ALL','RPE601','Research Publication and Ethics','PG',1),
('DCS','DCS 2026',2026,NULL,1,'ALL','RI760','Research Methodologies','PG',1),
('DCS','DCS 2026',2026,NULL,1,'CS701','CS701','Artificial Intelligence Techniques','PG',1),
('DCS','DCS 2026',2026,NULL,1,'CS703','CS703','Sensor Network & IoT','PG',1);

INSERT INTO batches(programme_id,label,start_year,end_year,status)
SELECT DISTINCT p.id,r.batch_label,r.start_year,r.end_year,'active'
FROM tmp_soict_student_curriculum r JOIN programmes p ON p.code=r.programme_code
LEFT JOIN batches b ON b.programme_id=p.id AND b.label=r.batch_label WHERE b.id IS NULL;
INSERT INTO courses(code,name,status)
SELECT DISTINCT r.course_code,r.course_name,'active' FROM tmp_soict_student_curriculum r
LEFT JOIN courses c ON c.code=r.course_code WHERE c.id IS NULL;
INSERT INTO programme_courses(programme_id,batch_id,course_id,semester,section,category,course_level,course_year)
SELECT DISTINCT p.id,b.id,c.id,r.semester,r.section,'core',r.course_level,r.course_year
FROM tmp_soict_student_curriculum r JOIN programmes p ON p.code=r.programme_code
JOIN batches b ON b.programme_id=p.id AND b.label=r.batch_label
JOIN courses c ON c.code=r.course_code
LEFT JOIN programme_courses pc ON pc.programme_id=p.id AND pc.batch_id=b.id AND pc.course_id=c.id
 AND pc.semester=r.semester AND pc.section=r.section WHERE pc.id IS NULL;
COMMIT;
DROP TEMPORARY TABLE tmp_soict_student_curriculum;
-- END SOICT STUDENT COHORT CURRICULA
