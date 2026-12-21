# Ψηφιακός Ξεναγός

Εφαρμογή Flutter για χώρους έκθεσης και μουσεία: αναγνώριση εκθεμάτων με κάμερα, πληροφορίες, χάρτης με πλοήγηση, προτάσεις και πλάνο επίσκεψης. Μεταπτυχιακή εργασία.

Κατάσταση: σκελετός με δοκιμαστικά (fake) δεδομένα. Δεν υπάρχει backend ούτε κάμερα ακόμη.

## Πρώτη εκκίνηση

Το repo περιέχει μόνο τον κώδικα Dart (`lib`, `test`, `assets`). Οι φάκελοι της πλατφόρμας (`android`) δημιουργούνται τοπικά:

```powershell
git clone https://github.com/dimimeimar/digitalGuideRepo.git
cd digitalGuideRepo
flutter create . --org com.despoina --project-name digital_guide --platforms=android
flutter pub get
flutter analyze
flutter test
flutter run
```

Το `flutter create .` δεν αντικαθιστά τα υπάρχοντα αρχεία. Αν ο `analyze` δείξει λάθη, στείλτε το αποτέλεσμα για διόρθωση: ο κώδικας δεν έχει γίνει compile ακόμη.

Δοκιμαστικός λογαριασμός: `demo@demo.gr` / `123456`

## Δομή

Δείτε το `docs/PLAN.md` για αρχιτεκτονική, φάσεις και ανοιχτά ερωτήματα, και το `docs/ER.md` για τη βάση.

- `lib/data/repositories`: διεπαφές (Auth, Catalog, Activity)
- `lib/data/fake`: υλοποιήσεις με δοκιμαστικά δεδομένα
- `lib/domain`: προτάσεις, πλάνο, αναγνώριση
- `lib/features`: οθόνες
- `assets/data`: `zones.json`, `exhibits.json`

## Πώς περνάμε στο Supabase

Γράφουμε υλοποιήσεις των διεπαφών (π.χ. `SupabaseAuthRepository`), φτιάχνουμε ένα `AppServices.supabase()` και αλλάζουμε τη γραμμή `AppServices.fake()` στο `lib/main.dart`. Οι οθόνες δεν αλλάζουν.
