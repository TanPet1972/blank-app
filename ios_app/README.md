# OIML Checker — Application Flutter iOS

Application de contrôle métrologique conforme OIML R 87.

## Prérequis

- Flutter SDK ≥ 3.0 : https://docs.flutter.dev/get-started/install
- Xcode ≥ 15 (macOS requis pour le build iOS)
- CocoaPods : `sudo gem install cocoapods`

## Installation

```bash
cd ios_app
flutter pub get
cd ios && pod install && cd ..
```

## Lancer sur simulateur iOS

```bash
flutter run -d iPhone
```

## Lancer sur appareil physique

1. Ouvrir `ios/Runner.xcworkspace` dans Xcode
2. Sélectionner votre appareil
3. Configurer la signature (Signing & Capabilities → Team)
4. `flutter run`

## Tests unitaires

```bash
flutter test
```

## Fonctionnalités

- Saisie de la quantité nominale Qn (5 g – 50 000 g)
- Lookup automatique de l'EMT (TNE) selon OIML R 87
- Calcul : moyenne, écart-type, min, max, médiane, Cpk
- Vérification des 3 critères OIML R 87
- Histogramme coloré (conforme / T1 / T2)
- Tableau des unités hors tolérance
- Thème clair / sombre automatique
