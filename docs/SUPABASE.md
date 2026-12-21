# Σύνδεση με το Supabase

Η εφαρμογή τρέχει με δύο τρόπους:
- **Χωρίς credentials**: δοκιμαστικά δεδομένα στη μνήμη (όπως μέχρι τώρα). Τα τεστ τρέχουν πάντα έτσι.
- **Με credentials**: πραγματική βάση, login και ιστορικό που αποθηκεύονται.

## 1. Δημιουργία πινάκων (μία φορά)

Στο Dashboard του project, άνοιξε το **SQL Editor**, δημιούργησε νέο query και τρέξε με τη σειρά:

1. Το περιεχόμενο του `supabase/migrations/0001_schema.sql` (πίνακες, trigger για το profile, δικαιώματα, RLS).
2. Το περιεχόμενο του `supabase/seed.sql` (η αίθουσα, 6 εκθέματα και booths, tags).

Το πρώτο script δεν ξανατρέχει: αν χρειαστεί να το ξαναδείς από την αρχή, σβήσε πρώτα τους πίνακες από το Table Editor ή φτιάξε νέο project. Το seed είναι ασφαλές να ξανατρέξει.

## 2. Ρυθμίσεις Auth

Στο Authentication, πάνω στον πάροχο Email:
- **Ανάπτυξη**: κλείσε το "Confirm email". Η ενσωματωμένη υπηρεσία email του Supabase έχει αυστηρούς περιορισμούς και χωρίς δικό σας SMTP δεν στέλνει σε οποιονδήποτε. Έτσι οι εγγραφές δοκιμής δεν κολλάνε.
- **Παραγωγή / παρουσίαση**: ενεργοποίησέ το μαζί με custom SMTP.

Η "Επαναφορά κωδικού" στέλνει email, αλλά ο σύνδεσμος δεν ανοίγει ακόμη την εφαρμογή (χρειάζεται deep link, θα το κάνουμε αργότερα).

## 3. Credentials

1. Στο Dashboard, Project Settings, ενότητα API: αντίγραψε το **Project URL** και το **anon (ή publishable) key**.
2. Φτιάξε στον φάκελο του repo ένα αρχείο `env.json` με αυτή τη μορφή:
   ```json
   {
     "SUPABASE_URL": "https://ΤΟ-PROJECT-ΣΟΥ.supabase.co",
     "SUPABASE_ANON_KEY": "το-anon-ή-publishable-key"
   }
   ```
   Το αρχείο είναι στο `.gitignore` και δεν ανεβαίνει στο GitHub.

Μην βάλεις ποτέ το `service_role` ή το "secret" key σε εφαρμογή. Το anon key είναι σχεδιασμένο να είναι δημόσιο: την ασφάλεια την κάνουν τα RLS policies του SQL.

## 4. Εκτέλεση

```powershell
flutter pub get
flutter run --dart-define-from-file=env.json
```

Στο VS Code: στο `.vscode/launch.json` πρόσθεσε στο configuration `"args": ["--dart-define-from-file=env.json"]`.

Έλεγχος: κάνε εγγραφή από την εφαρμογή. Στο Table Editor πρέπει να εμφανιστεί νέα γραμμή στον πίνακα `profiles` (την δημιουργεί το trigger). Μετά σάρωσε ένα έκθεμα: νέα γραμμή στο `scans`.

## 5. Πρώτος admin (για το μελλοντικό web admin)

Ο ρόλος δεν αλλάζει από την εφαρμογή. Στο SQL Editor:

```sql
update public.profiles set role = 'admin'
where id = (select id from auth.users where email = 'το-email-σου');
```

## 6. Όρια του free plan που μας αφορούν

- Το project **μπαίνει σε παύση μετά από 1 εβδομάδα αδράνειας**. Πριν από δοκιμή ή παρουσίαση, αν είναι σε παύση, το ξαναενεργοποιείς από το Dashboard.
- Βάση 500 MB και 1 GB αποθήκευσης αρχείων. Εικόνες, GLB και ήχος πάνε στο Storage, ποτέ μέσα στη βάση. Κρατάμε τα GLB μικρά (μέγιστο μέγεθος αρχείου 50 MB).
- Δεν υπάρχουν αυτόματα backups. Το `supabase/` στο repo είναι το αντίγραφο ασφαλείας του σχήματος.
