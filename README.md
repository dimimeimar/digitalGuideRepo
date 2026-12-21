# Ψηφιακός Ξεναγός

Εφαρμογή Flutter για χώρους έκθεσης και μουσεία: αναγνώριση εκθεμάτων με κάμερα, πληροφορίες, χάρτης με πλοήγηση, προτάσεις και πλάνο επίσκεψης. Μεταπτυχιακή εργασία.

Κατάσταση: λειτουργεί με δοκιμαστικά (fake) δεδομένα ή με Supabase, ανάλογα με το αν υπάρχει `env.json`. Η κάμερα και το μοντέλο αναγνώρισης δεν υπάρχουν ακόμη (προσομοίωση με κουμπί).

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

Δοκιμαστικός λογαριασμός (μόνο στο fake mode): `demo@demo.gr` / `123456`

Για πραγματική βάση δείτε το `docs/SUPABASE.md`: SQL από τον φάκελο `supabase/`, credentials στο `env.json` (αντίγραφο του `env.example.json`) και εκτέλεση με `flutter run --dart-define-from-file=env.json`.

## Δομή

Δείτε το `docs/PLAN.md` για αρχιτεκτονική, φάσεις και ανοιχτά ερωτήματα, και το `docs/ER.md` για τη βάση.

- `lib/data/repositories`: διεπαφές (Auth, Catalog, Activity)
- `lib/data/fake`: υλοποιήσεις με δοκιμαστικά δεδομένα
- `lib/data/supabase`: υλοποιήσεις με Supabase
- `supabase`: SQL σχήματος και δεδομένων
- `lib/domain`: προτάσεις, πλάνο, αναγνώριση
- `lib/features`: οθόνες
- `assets/data`: `zones.json`, `exhibits.json`
