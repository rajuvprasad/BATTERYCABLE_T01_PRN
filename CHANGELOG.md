# Change Log - Battery Cable EOL Tester V2.0 (INFAC T01)

Newest first. Each entry lists the commit(s), what changed, and anything to do on the client PC.

## 2026-12-30 - Data Console, part details saved per test, go-live preparation

- **Data Console (Work Data):** columns are as wide as their heading or longest value, whichever is wider, and are
  refitted on every search (horizontal scroll bar when needed). Headings and data are left aligned. CREATED DATE shows
  the full time, e.g. `30-Dec-2026 09:05:07 AM`.
- **PART MAKER is now PART NAME.** The old column was always blank, there is no such field in the database. The Excel
  export heading changes from `PART_MAKER` to `PART_NAME`.
- **PART STATUS goes back to ALL** when PART NUMBER is set back to ALL, so no tests are left out of the next search.
- **Part details are saved with each test.** `TESTING_DATA` has 7 new columns (`CAR_MAKER`, `PART_NAME`, `ALC`,
  `TRANSMISSION`, `CAR_MODEL`, `ENGINE`, `VARIANT`) and the Data Console shows these, so editing a part in SETTINGS no
  longer changes its old tests. Tests saved before this version show blanks in these columns.
- **Label file must be set.** The Test Console refuses a part with a blank label file and says what to do. Parts that
  need no label use `NO_BARCODE_PRINT_FILE`.
- **SETTINGS label file list** shows "Select" for a part without a label file (it kept showing the file of the part
  clicked before), and only an exact file name is matched.
- **Machine ID check.** The Test Console and SETTINGS close with a message if the machine ID is not set.
- **Screen size removed** from the main window and SETTINGS. It was left over from the old Label Maker screen.
- **New `tools/Copy-PartsFromOldVersion.ps1`:** one-time copy of the active parts, their lines and all logins from the
  old version into a clean V2.0 database. Shows what it would do; copies only with `-Copy`. Never changes the old database.
  It also makes `NO_BARCODE_PRINT_FILE` the first name in the installed `BarcodePrintFileNames.txt`.
- Files: `WorkData.cs`, `WorkData.Designer.cs`, `WorkData.resx`, `TestCenter.cs`, `Settings.cs`, `CLT.cs`,
  `CLT.Designer.cs`, `LabelPrintInfo.cs`, `Resources/Constants.cs`, `Common/DatabaseSchema.cs`,
  `Common/MachineIDSetting.cs` (new), `Common/Utils.cs` (removed), bundled `CLT.accdb`.
- **Client PC, go-live:** close both applications, rename the V2.0 `CLT.accdb` so a clean one is installed, run
  `git pull` and `./install.sh`, run the copy script, set the machine ID on the Admin page (every install clears it),
  then select the label file of every part in SETTINGS.

## 2026-12-19 - `0f398ea` Lot number and traceability code in the grids

- The LOT ID column in the Test Console results grid and in Data Console (Work Data) was always blank: it was bound
  to a field `LOT_ID` that V2 does not have (V2 saves the lot number as `LOT_NUMBER`). Display only - saved data and
  labels were never affected.
- **Test Console results grid:** the column is now headed **LOT NO** and shows the lot number (e.g. `0000019`),
  the same number printed on the label.
- **Data Console:** the LOT ID column is replaced by **TRACEABILITY CODE** (same position), and so is the column in
  the Excel export (header `TRACEABILITY_CODE`).
- Files: `TestCenter.Designer.cs`, `WorkData.Designer.cs`.
- **Client PC:** nothing to do.

## 2026-12-12 - `b5c50b9` Printed label scan verification

- **Scan the printed label.** After a PASS label prints, the operator scans it into the new "PRINTED LABEL SCAN DATA"
  box under the test results grid. Within 6 s of the print the first character must arrive; 2 s after it the text is
  checked: it must contain this test's traceability code (OK), otherwise NG. No scan within 6 s gives `***`.
  NG and `***` show a popup ("Scan NG" / "Scan Not Received") that must be OK'd. The next cycle starts only when
  the release pin wait and the scan (incl. popup) are both done. Same timings as the EOL project, no PLC alerts.
- **Scan checkbox** (left of the scan box). Checked on every part load; unchecked and locked for parts whose label
  file is `NO_BARCODE_PRINT_FILE` or blank. Switching it off or on needs a login (same login as SETTINGS).
- **Saved per test** in two new `TESTING_DATA` columns, `SCANNED_TEXT` / `SCAN_RESULT`:
  cable FAIL or no label file = `BARCODE SCAN NOT REQUIRED` / `NA`; checkbox off = `BARCODE SCAN SKIPPED` / `NA`;
  label print failed = `BARCODE SCAN FAILED` / `***`; no scan = `BARCODE SCAN NOT RECEIVED` / `***`;
  otherwise the scanned text / `OK` or `NG`.
- **SCAN RESULT column** in the Test Console results grid; **SCANNED TEXT** and **SCAN RESULT** columns in Work Data
  and its Excel export.
- Files: `TestCenter.cs`, `TestCenter.Designer.cs`, `WorkData.Designer.cs`, `WaterMarkTextBox.cs` (copied from EOL),
  `Resources/Constants.cs`, `Common/DatabaseSchema.cs`, bundled `CLT.accdb`.
- **Client PC:** nothing to do. The two columns are added to the existing `CLT.accdb` automatically at app start.

## 2026-12-01 - `9b297be` install.sh keeps BarcodePrintFileNames.txt

- On an upgrade, `install.sh` now keeps the existing `BarcodePrintFileNames.txt` in the install folder
  instead of overwriting it with the empty copy from the repo. A fresh install still gets the repo copy.
  No more need to back it up before upgrading.

## 2026-12-01 - `23c45f0` System date check, Label Print Info, save before print

- **System date check at startup.** If today's system date is earlier than the latest test date in
  `TESTING_DATA`, the app shows a warning in Tamil, English and Hindi ("system date has been tampered,
  report to your supervisor") and closes. Date only, checked only at startup. (`Common/SystemDateCheck.cs`, `Program.cs`)
- **HELP > Label Print Info (Ctrl+Shift+L).** New popup showing the label printer name (`EOL_LABEL_PRNTR`),
  the label file folder, this PC's machine ID, every PRN placeholder with an example value, and the label
  file rules. (`LabelPrintInfo.cs`, `CLT.cs`)
- **Placeholders in one place.** Printing and the popup both use `Common/LabelPlaceholders.cs`;
  add new placeholders there only.
- **Save first, then print.** The test record and lot counter are committed before the label prints, so a
  power loss can no longer leave a label without a record. If saving fails, no label is printed.
- **Print errors no longer crash the app.** A missing label file or a printer that refuses the job shows
  "Test data saved, but the label was NOT printed" with the reason.
- **Label date/time = test time.** `@ddMMyy@` and `@HH:mm:ss@` now use the test time (same as the database)
  instead of the time of printing.

## 2026-12-01 - `09b0ef5` Fix second label failing

- The temporary label file `EOL_LABEL_PRNTR_FILE.prn` was left open after printing, so the second test
  crashed with "file is being used by another process". It is now closed after reading. (`Common/RawPrinterHelper.cs`)

## 2026-12-01 - `79059c8` Ignore Release build output

- Added `.gitignore` for `bin/Release/` and `obj/Release/`.

## 2026-11-22 - `4a38121`, `3c38172` Fix lot number crash, daily running serial

- Fixed the crash after a production cable test (`lotNo` was never loaded, `Convert.ToInt32("")`).
- New table `PART_RUNNING_SERIAL` (same structure as T0A): the lot number runs per part and resets daily;
  it is advanced only on PASS, in the same transaction as the `TESTING_DATA` record.
- `Common/DatabaseSchema.cs` upgrades an existing client `CLT.accdb` on every start (creates the table,
  makes the `LOT_NUMBER` index non-unique), so the client database does not need to be replaced.
- `4a38121` first kept the counter per machine; `3c38172` corrected it to per part per day.

## 2026-11-20 - `6404037` install.sh

- `install.sh` builds and installs the app on a client PC (run from Git Bash as administrator). Keeps and
  backs up an existing `CLT.accdb`, creates shortcuts, copies the manual to `D:\Manual`.
- Note: this version overwrote `BarcodePrintFileNames.txt` with the empty copy from the repo
  (fixed 2026-12-01, see above).

## 2026-11-20 - `24cbeae` Initial code commit
