# Submission checklist (from the course guidelines)

| # | Deliverable | Where / how | Done |
|---|---|---|---|
| 1 | Source code on GitHub, named `StudentIDs_AndazStore` | `git remote add origin <url>` then `git push -u origin main`; make it public or add the instructor | ☐ |
| 2 | APK `Andaz_v1.0.apk` | `flutter build apk --release`, then rename `build/app/outputs/flutter-apk/app-release.apk` | ☐ |
| 3 | README.md with 10 sections | `README.md` | ☑ |
| 4 | 7+ screenshots | Capture on a phone and save to `docs/screenshots/` with the names used in README | ☐ |
| 5 | 2-5 min demo video `StudentIDs_AppDemo.mp4` | Suggested order: sign-up, then shop/search/filter, then product (USD price, zoom), then bag, then checkout, then admin status update and phone notification, then QR scan, then offline banner, then dark mode | ☐ |
| 6 | Database schema | `docs/firestore_schema.json` | ☑ |
| 7 | Test report | Fill in `docs/TEST_REPORT.md` on a real phone | ☐ |
| 8 | 10-15 slide presentation `StudentIDs_Presentation.pdf` | Problem, solution, architecture, features, advanced features, database, testing, demo, limitations, future work | ☐ |

Before submitting:
- [ ] `flutter analyze` shows no errors and `flutter test` passes
- [ ] `firebase deploy --only firestore:rules` done after the last rules change
- [ ] `docs/supabase_avatars.sql` run in Supabase
- [ ] Admin account works (`admins/{uid}` with `enabled: true`)
- [ ] Remove the old `hs_err_pid19012.log` from the project root (it's a Java crash log and is git-ignored)
