# BookHive

BookHive is a phone app for readers. You can keep track of your library, review books, sell or exchange copies, and talk with other readers. The app is in English, French and Arabic.

It is made with Flutter. Accounts and data are in Supabase. Firebase sends the push messages and hosts one small web page.

## Folders
| Folder | What is inside |
| --- | --- |
| `lib/core/` | Shared parts: settings, theme, navigation, widgets, models, services |
| `lib/features/` | One folder per feature, with `data/` (reads and saves), `logic/` (state) and `presentation/` (pages) |
| `lib/l10n/` | The texts: `app_en.arb`, `app_fr.arb`, `app_ar.arb` |
| `assets/` | Fonts and the app icon |
| `android/`, `ios/` | The phone projects |
| `supabase/migrations/` | The SQL files for the database |
| `supabase/functions/send-push/` | Sends push messages |
| `supabase/tests/` | Checks for the database and for push messages |
| `hosting/` | The web page behind shared post links |
| `test/` | The app tests |
| `docs/` | The design PDF |
| `releases/` | The newest signed app files. Git ignores this folder. |

## Run the app
Install Flutter, connect a phone or start an emulator, then:
```
flutter pub get
flutter run
```
The app uses the live database. To use another one, add `--dart-define=SUPABASE_URL=...` and `--dart-define=SUPABASE_PUBLISHABLE_KEY=...`.

After changing a text in the `.arb` files, run `flutter gen-l10n`.

## Test the app
```
flutter analyze
flutter test
```
`test/backend_test.dart` is skipped, because it needs a database. Use a local one (`supabase start`), **never the live one**: it creates accounts and books.
```
flutter test test/backend_test.dart --dart-define=RUN_BACKEND_TESTS=true --dart-define=SUPABASE_URL=http://127.0.0.1:54321 --dart-define=SUPABASE_PUBLISHABLE_KEY=<local publishable key>
```
The `.sql` files in `supabase/tests/` are also for a local database only. `node supabase/tests/send_push_test.mjs` checks the push messages without sending any.

## Build a release
The key must be ready on the PC (see [Sign a release](#sign-a-release)).

1. In `pubspec.yaml`, add 1 to the number after the `+` in `version`. Android refuses to update to a lower number, and Google Play wants a new one each time.
2. Build:
   ```
   flutter build apk --release
   flutter build appbundle --release
   ```
3. Copy the results to `releases/`, and remove the older ones:
   - `build/app/outputs/flutter-apk/app-release.apk` as `BookHive.apk`, to install on a phone
   - `build/app/outputs/bundle/release/app-release.aab` as `BookHive.aab`, for Google Play

### Sign a release
A release needs your key file and `android/key.properties`. Without them, the build stops with a message.

On the main PC, double-click `C:\BookHive-keys\make-key.bat` once. It makes both. To do it by hand:

1. Create the key outside the project. `keytool` comes with Android Studio.
   ```
   keytool -genkeypair -v -keystore C:\BookHive-keys\bookhive-upload.jks -storetype PKCS12 -keyalg RSA -keysize 2048 -validity 10000 -alias upload
   ```
2. Create `android/key.properties`:
   ```
   storeFile=C:/BookHive-keys/bookhive-upload.jks
   storePassword=<password>
   keyAlias=upload
   keyPassword=<the same password>
   ```

Keep a copy of the key and its password somewhere safe. Never put them in git. If you lose them, you can't update the app.

## Set up the database
**Back up the database first.** Then open the SQL editor in Supabase and run the files from `supabase/migrations/` one by one, in this order:

| | File | What it does |
| --- | --- | --- |
| 1 | `20261224100000_bookhive_schema.sql` | Tables |
| 2 | `20261224100100_bookhive_logic_and_security.sql` | Rules about who can see and change what |
| 3 | `20261224100200_bookhive_storage.sql` | Storage for photos |
| 4 | `20261226120000_bookhive_ads.sql` | Ads |
| 5 | `20261226180000_bookhive_confirmed_readers.sql` | Hides accounts whose email is not confirmed |
| 6 | `20261226200000_bookhive_page_counts.sql` | Fills in missing page counts of some books |
| 7 | `20261226210000_bookhive_remove_test_books.sql` | **Deletes** nine chosen books and their listings |

- Always run 1, 2 and 3 together: new tables stay locked until 2 has run.
- 6 and 7 are only for the live BookHive database. A new database doesn't need them.
- All of them can be run again safely.

In *Authentication > URL Configuration*, add `com.example.bookhive://login-callback` to the redirect URLs. Confirming an email and resetting a password need it.

## Activate a package
The app takes no payment. An order waits until you have received the money. In the SQL editor, find the order, then activate it:
```sql
select id, user_id, package, months, total_dzd from package_orders where status = 'pending';
select public.activate_package_order('<order id>');
```
The prices are in the `package_prices` table.

## Block an ad
Ads appear without a check. In the SQL editor, look at the reported ads:
```sql
select a.id, a.title, a.body, a.is_blocked, count(*) as reports,
       array_agg(distinct r.reason) as reasons
  from ads a join ad_reports r on r.ad_id = a.id group by a.id order by reports desc;
```
Block one, or show it again:
```sql
select public.block_ad('<ad id>');
select public.block_ad('<ad id>', false);
```
Readers can't activate packages or block ads.

## Publish the web page
Shared links look like `https://bookhive-9333c.web.app/post/<id>`. On Android they open the app. Without the app, the page in `hosting/` explains what BookHive is. After changing it:
```
firebase login
firebase deploy --only hosting
```
`hosting/.well-known/assetlinks.json` links the page to the signing key. When the app is on Google Play, also add the SHA-256 shown in *Play Console > App integrity*.

## Set up push messages
1. In the Firebase console, open *Project settings > Service accounts* and create a private key (a JSON file). Never put it in git.
2. Save the secrets and publish the function:
   ```
   supabase secrets set PUSH_WEBHOOK_SECRET=<a long random text>
   supabase secrets set FIREBASE_SERVICE_ACCOUNT="$(cat service-account.json)"
   supabase functions deploy send-push --no-verify-jwt
   ```
3. In Supabase, open *Database > Webhooks*. Call `send-push` on every insert in `public.notifications`, with the header `x-webhook-secret` set to the same text.

## Before publishing in the stores
- Have the Terms of Service and the Privacy Policy reviewed (`termsBody` and `privacyBody` in the texts).
- iPhone: replace the `com.example.*` app ids. Push messages also need a Firebase iOS app and an Apple push key. Keep the `com.example.bookhive://` links as they are.
