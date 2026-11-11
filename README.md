# WSB Todo App

Aplikacja Flutter na iOS i Androida do zarządzania zadaniami, wykorzystująca
Firebase Authentication i Cloud Firestore.

## Funkcje

- Rejestracja i logowanie emailem oraz hasłem lub kontem Google.
- Uzupełnianie brakujących danych profilu przy logowaniu przez Google.
- Dodawanie, edycja i usuwanie zadań, terminy oraz statusy realizacji.
- Opcjonalna lokalizacja wybierana na mapie i adres zapisany razem z zadaniem.
- Apple Maps na iOS i OpenStreetMap na Androidzie.
- Odczytywanie adresów z danych OpenStreetMap przez Photon.

## Uruchomienie

Projekt wymaga Fluttera z Dart SDK zgodnym z `pubspec.yaml`, Firebase CLI oraz
narzędzi dla wybranej platformy. Dla iOS są to Xcode i CocoaPods, a dla Androida
Android SDK.

1. Pobierz zależności i przygotuj lokalną konfigurację Firebase.

   ```sh
   flutter pub get
   cp firebase.example.json firebase.json
   firebase login
   dart pub global activate flutterfire_cli
   flutterfire configure --project TWOJ_PROJEKT_FIREBASE --platforms=android,ios
   ```

2. W swoim projekcie Firebase włącz Cloud Firestore oraz metody logowania
   Email/Password i Google. Zarejestruj aplikacje zgodnie z ich identyfikatorami
   w plikach projektu. Dla logowania Google na Androidzie skonfiguruj odciski
   certyfikatu podpisującego aplikację.

3. Przygotuj lokalne pliki konfiguracyjne wygenerowane dla swojego projektu.

   - `lib/firebase_options.dart`
   - `android/app/google-services.json`
   - `ios/Runner/GoogleService-Info.plist`

   Dla iOS ustaw `CFBundleURLSchemes` w `ios/Runner/Info.plist` na wartość
   `REVERSED_CLIENT_ID` ze swojego `GoogleService-Info.plist`.

4. Wdróż reguły do swojego projektu Firebase i uruchom aplikację.

   ```sh
   firebase deploy --only firestore:rules --project TWOJ_PROJEKT_FIREBASE
   flutter run
   ```

Lokalne pliki konfiguracyjne Firebase, dane do podpisywania aplikacji, ustawienia
IDE oraz pliki generowane są pomijane przez `.gitignore`.

## Weryfikacja

```sh
flutter analyze
flutter test
```

## Źródła danych mapowych

Mapy na iOS wykorzystują Apple MapKit. Mapy na Androidzie oraz dane adresowe
pochodzą z [OpenStreetMap](https://www.openstreetmap.org/copyright).
Adresy są odczytywane przez [Photon](https://github.com/komoot/photon).
Endpoint usługi adresowej można ustawić przez
`--dart-define=TASK_ADDRESS_ENDPOINT=https://twoj-serwer/reverse`.
