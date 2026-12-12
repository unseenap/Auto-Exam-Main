# Date-sheet upload

Use **ict-end-semester-december-2026.csv** for the School of Information and Communication Technology end-semester examinations, 15–28 December 2026. It contains 314 paper/cohort rows and is the only date-sheet CSV in this folder. It replaces the earlier DRAFT and CORRECTED exports.

For a fresh database, import `database/schema.sql` followed by `database/seed.sql`. For an existing database, select the app database and run `database/soict-student-curriculum-2026.sql` to add the required masters without loading a clean-install schema. This setup does not import papers or modify student records.

In the app, create/select a **draft** end-semester cycle covering 15–28 December 2026, select the required admission batches, and enable all dates used in the CSV. Configure shift 1 as **10:00–13:00** and shift 2 as **14:30–17:30**, each 180 minutes. Open **Date sheet → Import workbook**, upload this CSV and click **Validate schedule**. Use the new preview rather than a previous failed upload. After reviewing 314 ready rows and 0 invalid rows, import the papers once.

The file uses the baseline's canonical **UVL** code for ECE VLSI, replacing provisional **UEV** in the earlier exports. The MCA and PhD codes **PCA**, **PCD** and **DCS** match the supplied student rolls. **UEA 2024-2028** is used for semester 7 as confirmed by the user. That same batch also has semester-5 curriculum rows; assign each actual student to their correct semester.

Integrated CSE semester 9 uses separate **AIR**, **SE** and **DS** registration-group sections. PhD alternative papers use sections **CS701** and **CS703**; the two common PhD papers use **ALL**. Student assignments to these groups must reflect actual enrolment before eligibility and seating generation. SQL setup cannot infer those assignments from the PDF.

The user-confirmed final exam date is **28 December 2026**. The PDF's incorrect 2027/2028 labels were corrected. Semester-9 integrated ECE mappings require **IEC** to support 10 semesters; the seed and additive setup include that correction. **CS310** is named **Computer Networks**, as approved. Credits and priorities not supplied by the PDF use application defaults on new mappings, while existing curriculum metadata is preserved.

Neither the baseline nor the additive master-data setup inserts an examination cycle, changes a saved cycle's timings, reassigns students, or revalidates an old import preview. Those steps remain in the app.
