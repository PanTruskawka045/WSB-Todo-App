# WSB Todo App

Mobilna aplikacja do zarządzania zadaniami na iOS i Androida, napisana we Flutterze.
Dane użytkowników i zadań są przechowywane w Firebase (Authentication i Cloud Firestore),
a aplikacja działa również bez dostępu do internetu.

## Funkcje

### Konto użytkownika
- **Rejestracja i logowanie emailem.** Formularz sprawdza poprawność adresu, minimalną
  długość hasła i zgodność powtórzonego hasła. Błędy Firebase są wyświetlane
  jako czytelne komunikaty po polsku.
- **Logowanie przez Google.** Jednym przyciskiem, bez zakładania osobnego konta.
- **Profil użytkownika.** Po zalogowaniu aplikacja zapisuje imię, nazwisko i zdjęcie
  (z konta Google lub nazwy wyświetlanej). Istniejące dane nie są nadpisywane,
  uzupełniane są tylko brakujące pola.
- **Ekran konta.** Wyświetla awatar i nazwę użytkownika oraz pozwala się wylogować.

### Zarządzanie zadaniami
- **Dodawanie zadań.** Każde zadanie ma tytuł, opcjonalny opis i termin wykonania wybierany z kalendarza.
- **Lista zadań.** Zadania są posortowane według terminu i odświeżają się na bieżąco.
  Gdy lista jest pusta, wyświetlany jest odpowiedni komunikat.
- **Szczegóły zadania.** Osobny ekran z pełnym opisem, terminem, lokalizacją i statusem.
- **Statusy.** Nierozpoczęte, W trakcie lub Gotowe, zmieniane jednym dotknięciem
  na ekranie szczegółów.
- **Edycja i usuwanie.** Każde pole zadania można zmienić. Usunięcie wymaga potwierdzenia.
- **Oznaczenie po terminie.** Niezakończone zadania z minionym terminem dostają
  ostrzeżenie „Po terminie”, które pojawia się automatycznie o północy.

### Lokalizacja zadania
- **Wybór miejsca na mapie.** Do zadania można opcjonalnie przypisać punkt,
  dotykając mapy. Lokalizację można później zmienić lub usunąć.
- **Bieżąca pozycja.** Mapa wyśrodkowuje się na pozycji użytkownika (po wyrażeniu zgody).
  Bez zgody punkt nadal można wskazać ręcznie.
- **Automatyczny adres.** Dla wybranego punktu aplikacja ustala adres (ulica, numer,
  kod pocztowy, miasto, kraj) na podstawie danych OpenStreetMap przez usługę Photon.
- **Podgląd na mapie.** Lokalizację zapisanego zadania można otworzyć na mapie
  z ekranu szczegółów.
- **Mapy dopasowane do platformy.** Apple Maps na iOS i OpenStreetMap na Androidzie.

### Tryb offline
- **Praca bez internetu.** Zadania można dodawać, edytować, usuwać i zmieniać ich status
  bez połączenia. Dane są zapisywane lokalnie i zostają po ponownym uruchomieniu aplikacji.
- **Automatyczna synchronizacja.** Zmiany są wysyłane na serwer, gdy tylko wróci internet.
- **Status synchronizacji.** Zadania z niewysłanymi zmianami mają oznaczenie
  „Oczekuje na synchronizację”. Jeśli serwer odrzuci zmianę, aplikacja wyświetla komunikat.

### Bezpieczeństwo
- **Dostęp tylko do własnych danych.** Reguły Firestore pozwalają każdemu użytkownikowi
  czytać i zmieniać wyłącznie jego profil i zadania.
- **Walidacja po stronie serwera.** Reguły sprawdzają typy pól, limity długości
  i dozwolone wartości statusu, niezależnie od aplikacji.
- **Firebase App Check.** Serwer przyjmuje zapytania tylko z prawdziwej aplikacji.

## Technologie

- **Flutter / Dart** — interfejs i logika aplikacji
- **Firebase Authentication** — logowanie emailem i przez Google
- **Cloud Firestore** — baza danych z obsługą trybu offline
- **Firebase App Check** — weryfikacja aplikacji
- **flutter_map, Apple Maps** — mapy
- **Geolocator** — pozycja urządzenia
- **Photon (OpenStreetMap)** — ustalanie adresów

## Struktura projektu

```text
lib/
├── main.dart          # Punkt wejścia
├── app/               # Inicjalizacja, motyw i główne ekrany
└── features/
    ├── auth/          # Logowanie i rejestracja
    ├── profile/       # Profil i ekran konta
    ├── tasks/         # Zadania: modele, baza danych, ekrany
    └── location/      # Mapy i adresy
```

Każdy moduł dzieli się na `data` (połączenie z usługami), `domain` (modele)
i `presentation` (ekrany i komponenty).
