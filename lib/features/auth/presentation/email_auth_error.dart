String emailAuthErrorMessage(String code, {required bool registering}) =>
    switch (code) {
      'invalid-email' => 'Wpisz poprawny adres email.',
      'email-already-in-use' => 'Konto z tym adresem email już istnieje.',
      'weak-password' => 'Hasło jest zbyt słabe. Użyj silniejszego hasła.',
      'invalid-credential' ||
      'wrong-password' ||
      'user-not-found' => 'Nieprawidłowy email lub hasło.',
      'user-disabled' => 'To konto zostało wyłączone.',
      'too-many-requests' => 'Zbyt wiele prób. Spróbuj ponownie później.',
      'network-request-failed' =>
        'Sprawdź połączenie z internetem i spróbuj ponownie.',
      'operation-not-allowed' => 'Logowanie emailem jest obecnie niedostępne.',
      _ =>
        registering
            ? 'Nie udało się utworzyć konta. Spróbuj ponownie.'
            : 'Nie udało się zalogować. Spróbuj ponownie.',
    };
