# Reunitool Mobile

Cette surface appartient à l'application mobile Flutter dans `apps/mobile/`. Une coquille Flutter est présente ; elle ne démarre pas l'API ni les services locaux.

## Toolchain et commandes

La version Flutter autoritaire est `3.47.5`, définie dans le `.fvmrc` à la racine. Installez FVM si nécessaire, puis depuis la racine exécutez `fvm install`; FVM lit le pin du `.fvmrc`. Vérifiez le SDK actif avec `fvm flutter --version`. Dart est fourni par ce SDK Flutter : ne créez pas de pin Dart séparé. La contrainte `environment.sdk` de `pubspec.yaml` décrit la compatibilité du code, pas un second pin.

Depuis la racine du dépôt :

```sh
cd apps/mobile
fvm flutter pub get
fvm flutter run
fvm flutter test
```

Consultez [`../../TOOLCHAIN.md`](../../TOOLCHAIN.md) pour la politique de versions complète.
