# BookHive

A Flutter app for readers: track a library, review books, sell or exchange copies, and talk with other readers.

It uses `flutter_bloc`, `go_router` and `get_it`, Supabase for accounts and data, a local copy of the library for offline use, and Firebase Cloud Messaging for push. The app is in English, French and Arabic.

## Project structure
- `lib/core/`: configuration, theme, router, shared widgets, models, services, local database
- `lib/features/<feature>/`: `data/` (repositories), `logic/` (blocs and cubits), `presentation/` (screens and widgets)
- `lib/l10n/`: translations (`app_en.arb`, `app_fr.arb`, `app_ar.arb`) and the generated classes
- `supabase/migrations/`: tables, rules, triggers and storage
- `supabase/functions/send-push/`: sends alerts to phones
- `supabase/tests/`: checks for the database rules
- `hosting/`: the web page behind shared post links

## Run the app
```
flutter pub get
flutter gen-l10n
flutter run
```
To use another Supabase project, add `--dart-define=SUPABASE_URL=...` and `--dart-define=SUPABASE_PUBLISHABLE_KEY=...`.

## Set up the database
The app needs the files in `supabase/migrations/`, run in order. `…_ads.sql` adds the ads; without it the app works, but shows no ads. `…_confirmed_readers.sql` hides the accounts whose email is not confirmed.

1. **Back up the database first.** The migrations keep existing rows, but they replace the access rules (RLS policies) of the app's tables.
2. Run them with `supabase db push`, or paste them one by one in the SQL editor.
3. In *Authentication > URL Configuration*, add `com.example.bookhive://login-callback` to the redirect URLs. Email confirmation and password reset need it.

They can be run again safely, and they upgrade tables of an older layout: rows and old columns are kept. Duplicates where a key is needed stop them before anything changes. After the first file, new tables stay locked until the second one has run, so run them all.

## Activate a package order
The app takes no payment. An order waits until the team has received the money. Then, in the SQL editor:
```sql
select id, user_id, package, months, total_dzd from package_orders where status = 'pending';
select public.activate_package_order('<order id>');
```
Readers cannot call this function. Prices are in the `package_prices` table.

## Block an ad
Ads go live without a check. In the SQL editor, list the reported ads, then block or unblock one:
```sql
select a.id, a.title, a.body, a.is_blocked, count(*) as reports,
       array_agg(distinct r.reason) as reasons
  from ads a join ad_reports r on r.ad_id = a.id group by a.id order by reports desc;
select public.block_ad('<ad id>');
select public.block_ad('<ad id>', false);
```
Readers cannot call this function either.

## Push notifications
Alerts always appear inside the app. To also send them to Android phones:

1. In the Firebase console, open *Project settings > Service accounts* and create a private key (a JSON file).
2. Set the secrets and deploy the function:
   ```
   supabase secrets set PUSH_WEBHOOK_SECRET=<a long random text>
   supabase secrets set FIREBASE_SERVICE_ACCOUNT="$(cat service-account.json)"
   supabase functions deploy send-push --no-verify-jwt
   ```
3. In *Database > Webhooks*, call `send-push` on every insert in `public.notifications`, with the header `x-webhook-secret` set to the same text.

The function reads the readers' devices with the project's `default` secret key, which Supabase provides in `SUPABASE_SECRET_KEYS`. It uses the older `SUPABASE_SERVICE_ROLE_KEY` only when that key is missing.

Never commit the JSON file. Push on iOS still needs a Firebase iOS app and an Apple push key.

## Post links
Shared links look like `https://bookhive-9333c.web.app/post/<id>`. Android opens them in BookHive; without the app, `hosting/index.html` explains what BookHive is. The page never shows the post. Publish it with:
```
firebase login
firebase deploy --only hosting
```
`hosting/.well-known/assetlinks.json` holds the SHA-256 of the signing certificate. When the app is on Google Play, add the one shown in *Play Console > App integrity* as well.

## Tests
```
flutter test
```
`test/backend_test.dart` runs the real repositories against a database. Use a local one (`supabase start`), never production, because it creates accounts and books:
```
flutter test test/backend_test.dart \
  --dart-define=RUN_BACKEND_TESTS=true \
  --dart-define=SUPABASE_URL=http://127.0.0.1:54321 \
  --dart-define=SUPABASE_PUBLISHABLE_KEY=<local publishable key>
```
`node supabase/tests/send_push_test.mjs` checks the push function without contacting Supabase or Firebase.

`bookhive_test.sql`, `ads_test.sql` and `confirmed_readers_test.sql` in `supabase/tests/` check the access rules on a local database.

## Sign a release
The Android app id is `com.bookhivedz.app`. Release builds need your own key, and stop with an error when `android/key.properties` is missing.

On the main PC, double-click `C:\BookHive-keys\make-key.bat` once: it does steps 1 and 2. By hand:

1. Create it once, outside the project, with the `keytool` that comes with Android Studio:
   ```
   keytool -genkeypair -v -keystore C:\BookHive-keys\bookhive-upload.jks -storetype PKCS12 -keyalg RSA -keysize 2048 -validity 10000 -alias upload
   ```
2. Create `android/key.properties`. Git ignores it:
   ```
   storeFile=C:/BookHive-keys/bookhive-upload.jks
   storePassword=<password>
   keyAlias=upload
   keyPassword=<the same password>
   ```
3. Build with `flutter build appbundle` for Google Play, or `flutter build apk` to install it yourself.

Keep a copy of the key and its password somewhere safe. Never commit them.

## Before publishing
- Replace the `com.example.*` ids of the iOS app. The `com.example.bookhive://` links stay as they are: the redirect URL in Supabase uses them.
- Have the Terms of Service and Privacy Policy (`termsBody` and `privacyBody` in the translations) reviewed.
