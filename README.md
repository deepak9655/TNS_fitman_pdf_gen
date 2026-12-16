# TNS Fitment Cert

Offline-first Flutter Android app for TECH NET SYSTEMS to manage school-bus dashcam fitment records and issue A4 CCTV installation / warranty certificate packets.

## Run

1. Install Flutter (stable) and Android Studio / Android SDK.
2. From this directory, run `flutter pub get`.
3. Connect an Android device (camera permission is requested when scanning or taking a photo) and run `flutter run`.

The sandbox used to prepare this repository does not have the Flutter SDK installed, so a local Flutter build/test could not be executed here.

## Included

- Material 3 fleet dashboard with pending/completed status, search, fleet progress (136 buses by default), fleet Excel import, and ZIP + master workbook export.
- SQLite persistence for fleet vehicles, project defaults and SIM-to-login mapping. Data and captured photos are stored under the app's private documents directory; no account or network is required.
- Project profile settings and local copies of the three master compliance PDFs.
- T98 IMEI / Airtel ICCID scanning with strict format validation, camera capture and compression, SD card selection, optional signature capture.
- A4 certificate generation with QR login payload, photo evidence, installer seal and declaration; attached invoice, warranty and datasheet PDFs are appended in configured order. Preview, print and share actions are provided after generation.
- Spreadsheet import expects a header row with `reg_no, reg_year, chassis_no, engine_no, make, model, rto, school_name, address, mobile`; optional SIM columns: `iccid, sim_number, portal_user, portal_pass`.

## Notes

- The workbook/ZIP export contains certificates that have already been generated on this device and includes the master Excel workbook.
- IMEI / SIM / portal credentials are sensitive fleet information. They remain in local SQLite and in the generated QR code/certificate; protect exported PDFs and ZIP files accordingly.
- PDF attachments are imported into the app's private storage. Password-protected or invalid PDFs are skipped during packet assembly; the generated certificate remains available.
- `syncfusion_flutter_pdf` is used to append source PDF pages by rendering each source page template into the final document. Confirm any applicable Syncfusion licensing requirements before distributing the app.
