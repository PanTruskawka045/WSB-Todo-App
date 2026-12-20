# WSB Todo App

Aplikacja Flutter na iOS i Androida do zarządzania zadaniami, wykorzystująca
Firebase Authentication i Cloud Firestore.

## Funkcje

- Rejestracja i logowanie emailem oraz hasłem lub kontem Google.
- Firebase App Check: Play Integrity na Androidzie i DeviceCheck na iOS.
- Uzupełnianie brakujących danych profilu przy logowaniu przez Google.
- Dodawanie, edycja i usuwanie zadań, terminy oraz statusy realizacji.
- Zapis zadań offline i automatyczna synchronizacja po odzyskaniu internetu.
- Opcjonalna lokalizacja wybierana na mapie i adres zapisany razem z zadaniem.
- Apple Maps na iOS i OpenStreetMap na Androidzie.
- Odczytywanie adresów z danych OpenStreetMap przez Photon.

## Struktura kodu

Kod jest podzielony według funkcji aplikacji. W każdym module katalog `data`
zawiera integracje z usługami, `domain` modele i reguły danych, a `presentation`
ekrany oraz mniejsze komponenty interfejsu.

```text
lib/
├── main.dart                 # Punkt wejścia
├── firebase_options.dart     # Lokalny plik generowany przez FlutterFire
├── app/                      # Inicjalizacja, motyw, nawigacja i łączenie modułów
└── features/
    ├── auth/                 # Logowanie Google/email i stan sesji
    ├── profile/              # Zapis profilu, ekran konta i awatar
    ├── tasks/                # Modele, repozytorium Firestore i interfejs zadań
    └── location/             # Adresy, wybór punktu i mapy dla obu platform
```

Modele zadań nie zależą od Firebase. Konwersję dokumentów Firestore obsługuje
`TaskMapper`, a operacje odczytu i zapisu `TaskRepository`. Ekrany zadań przyjmują
funkcje zwrotne; połączenie ich z repozytorium znajduje się w `app/signed_in_screen.dart`.
Importy kodu aplikacji używają ścieżek `package:wsb_todo_app/...`.

Testy w `test/app/` oraz `test/features/` odpowiadają strukturze kodu i obejmują
nawigację, logowanie, profile, zadania oraz wybór lokalizacji. Pliki platformowe
pozostają w standardowych katalogach Fluttera `android/` i `ios/`.

## Tryb offline

Na iOS i Androidzie zadania oraz oczekujące zmiany są przechowywane lokalnie
przez Firestore, także po ponownym uruchomieniu aplikacji. Zalogowany użytkownik
może dodawać, edytować i usuwać zadania oraz zmieniać ich status bez internetu.
Formularz zamyka się po potwierdzeniu zapisu w lokalnej pamięci, bez czekania
na serwer. Zadania z niewysłanymi zmianami mają oznaczenie
**Oczekuje na synchronizację**, które znika po potwierdzeniu przez serwer.

Firestore automatycznie wysyła kolejkę po odzyskaniu połączenia, korzystając
z tych samych identyfikatorów dokumentów. W razie równoczesnych zmian na kilku
urządzeniach obowiązują [reguły synchronizacji Firestore](https://firebase.google.com/docs/firestore/manage-data/enable-offline).
Odrzucenie zapisu przez serwer jest zgłaszane komunikatem w aplikacji.
Pierwsze logowanie, pobranie niebuforowanych map i odczytywanie adresów
wymagają internetu.

Weryfikacja na urządzeniu:

1. Zaloguj się online, a następnie wyłącz internet.
2. Dodaj zadanie; formularz powinien się zamknąć, a zadanie pojawić na liście
   z oznaczeniem oczekującej synchronizacji.
3. Edytuj zadanie i zmień jego status. Uruchom ponownie aplikację bez internetu
   i sprawdź, czy zmiany pozostały na liście.
4. Włącz internet. Oznaczenie powinno zniknąć, a w Firestore powinien istnieć
   jeden dokument z najnowszymi danymi zadania.
5. Usuń zadanie offline i ponownie włącz internet; dokument powinien zniknąć
   również z Firestore.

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

4. Skonfiguruj App Check zgodnie z sekcją poniżej, wdróż reguły i uruchom aplikację.

   ```sh
   firebase deploy --only firestore:rules --project TWOJ_PROJEKT_FIREBASE
   flutter run
   ```

Lokalne pliki konfiguracyjne Firebase, dane do podpisywania aplikacji, ustawienia
IDE oraz pliki generowane są pomijane przez `.gitignore`.

## App Check na darmowym planie Spark

App Check jest [bezpłatny również na planie Spark](https://firebase.google.com/pricing/).
Ta aplikacja korzysta z Play Integrity (Android) i DeviceCheck (iOS), bez Cloud
Functions i bez reCAPTCHA. Nie wymaga włączania rozliczeń ani przejścia na Blaze.
Obowiązują jednak [limity dostawców](https://firebase.google.com/docs/app-check#quotas_and_limits):
Play Integrity ma domyślnie 10 000 wywołań dziennie, a DeviceCheck podlega limitom
Apple. Pozostaw domyślny TTL tokenów (1 godzina); SDK buforuje i automatycznie
odświeża tokeny. Aplikacja nie wymusza odświeżenia przy każdej operacji Firestore.

### Praca lokalna i emulatory

`flutter run` (tryb debug) używa dostawców debug na obu platformach. Dzięki temu
można testować na emulatorze Androida i symulatorze iOS bez atestacji urządzenia.

1. W Firebase Console otwórz **Security → App Check → Apps**. Dla odpowiedniej
   aplikacji wybierz **Manage debug tokens**.
2. Uruchom aplikację i odczytaj token App Check z logów. Na iOS w Xcode otwórz
   **Product → Scheme → Edit Scheme → Run → Arguments** i dodaj
   `-FIRDebugEnabled` do **Arguments Passed On Launch**, potem uruchom ponownie.
3. Dodaj wygenerowany token do listy debug tokens właściwej aplikacji w konsoli,
   a następnie uruchom aplikację ponownie. Każda instalacja może mieć osobny token.

Token debug jest sekretem: nie zapisuj go w repozytorium ani nie udostępniaj.
Dostawca debug służy wyłącznie do testów. Tryby `--profile` i `--release` zawsze
korzystają z Play Integrity / DeviceCheck.

### Atestacja w wydaniu produkcyjnym

- **Android:** zarejestruj aplikację w App Check z dostawcą **Play Integrity**
  i SHA-256 certyfikatu podpisującego wydanie. Dla dystrybucji przez Google Play
  połącz Play Integrity API z tym samym projektem Firebase w Play Console;
  użyj SHA-256 certyfikatu App Signing. Dla APK instalowanych poza sklepem
  ustaw zgodnie z dokumentacją `PLAY_RECOGNIZED` i `LICENSED` jako niewymagane
  oraz poziom **Device integrity**. W tym repozytorium build release jest obecnie
  podpisywany kluczem debug; przed publikacją skonfiguruj własny klucz wydania.
- **iOS:** zarejestruj aplikację z dostawcą **DeviceCheck**. W Apple Developer
  utwórz klucz DeviceCheck i wprowadź go w konsoli Firebase wraz z Key ID i Team ID.
  Klucz `.p8` pozostaje poza aplikacją i repozytorium. Produkcyjna konfiguracja
  Apple wymaga członkostwa Apple Developer Program; jest to osobny koszt Apple,
  niezależny od darmowego Firebase. Testy z dostawcą debug nie wymagają tego klucza.

### Włączenie ochrony Firestore

Po zarejestrowaniu obu aplikacji i tokenów debug sprawdź, czy żądania w zakładce
App Check są oznaczone jako **Verified**. Następnie dla **Cloud Firestore** włącz
**Enforce**. Dopiero wtedy Firebase odrzuca żądania bez poprawnego tokenu;
wcześniej SDK wysyła tokeny, a konsola pozwala monitorować ruch. Włączenie
wymuszania może potrwać do 15 minut. Najpierw udostępnij wersję z App Check
wszystkim użytkownikom, ponieważ starsze wersje utracą dostęp po włączeniu ochrony.

Wymuszanie App Check jest ustawieniem usługi w Firebase Console, a nie częścią
`firestore.rules`. Reguły nadal ograniczają dostęp do danych właściciela.
Ta instrukcja dotyczy ochrony Firestore; ochrona Authentication jest osobnym
ustawieniem, którego dostępność i wymagania należy sprawdzić przed włączeniem.

Dokumentacja: [Flutter App Check](https://firebase.google.com/docs/app-check/flutter/default-providers),
[dostawca debug](https://firebase.google.com/docs/app-check/flutter/debug-provider),
[Play Integrity](https://firebase.google.com/docs/app-check/android/play-integrity-provider),
[DeviceCheck](https://firebase.google.com/docs/app-check/ios/devicecheck-provider).

## Weryfikacja

`firebase_app_check` jest przypięty do konkretnego commita oficjalnego FlutterFire.
Opublikowana wersja 0.5.1 ma błędne wymaganie CocoaPods `FirebaseAppCheck ~> 12.19.3`;
użyta rewizja korzysta z `Firebase/AppCheck`, który dobiera istniejącą wersję
biblioteki bez obniżania wersji Firebase Core i Firestore.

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
