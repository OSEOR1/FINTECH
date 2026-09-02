# easyExchange — application mobile

Client Flutter (Android / iOS / web) de la plateforme easyExchange.
Il consomme la même API Spring Boot que l'application web (`apps/backend-spring`).

## Prérequis

- Flutter 3.38+ / Dart 3.10+
- Le backend et PostgreSQL, si l'on veut autre chose que les données de démo

## Démarrage rapide

### Sans backend (données de démo)

L'application tourne intégralement sur `MockAppRepository` : aucun réseau, pas
d'écran de connexion, utile pour travailler l'UI.

```bash
flutter run -d chrome --dart-define=USE_MOCK_DATA=true
```

### Avec le vrai backend

1. Démarrer PostgreSQL et créer la base une seule fois :

   ```bash
   psql -U postgres -c "CREATE DATABASE easyexchange"
   ```

   Le schéma est généré au démarrage (`spring.jpa.hibernate.ddl-auto=update`).

2. Lancer l'API (port `8001`) :

   ```bash
   cd ../backend-spring && ./mvnw spring-boot:run
   ```

3. Lancer l'application :

   ```bash
   flutter run -d chrome --web-port=5173
   ```

> **Le port compte en web.** `app.cors.allowed-origins` n'autorise que
> `5173` et `5174`. Sur un autre port le navigateur bloque chaque appel.
> Sur émulateur Android, `localhost` désigne l'émulateur : voir ci-dessous.

## Configuration

Tout passe par `--dart-define` (voir `lib/core/config/app_config.dart`) :

| Clé | Défaut | Rôle |
| --- | --- | --- |
| `API_BASE_URL` | `http://localhost:8001/api` | Racine de l'API, préfixe `/api` inclus, sans `/` final |
| `USE_MOCK_DATA` | `false` | `true` = données en mémoire, aucun appel réseau |

Émulateur Android (`localhost` y désigne l'émulateur lui-même) :

```bash
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8001/api
```

## Tests

```bash
flutter test                          # unitaires + widgets (hermétique)
flutter test --dart-define=E2E=true   # + suite end-to-end sur backend réel
```

La suite `test/e2e_live_backend_test.dart` parle à une vraie API et à une vraie
base ; elle s'auto-ignore sans `E2E=true`, pour que la CI reste hermétique.

> `TestWidgetsFlutterBinding` installe un `HttpOverrides` qui répond **400 vide**
> à toute requête réseau. Tout test qui doit réellement sortir sur le réseau
> doit faire `HttpOverrides.global = null`.

## Architecture

```
lib/
  core/
    api/       ApiClient (JWT, refresh transparent sur 401), TokenStorage
    config/    AppConfig (--dart-define)
    router/    createRouter(AuthState) — redirection selon la session
    theme/     Tokens alignés sur le Tailwind de l'app web
    widgets/   Briques partagées (PinPad, ConfirmPinSheet, cartes…)
  data/
    models/      Modèles de domaine
    repository/  AppRepository + MockAppRepository + ApiAppRepository
    auth/        AuthApi (register / login / refresh)
  features/    Un dossier par écran
  state/       AuthState (session) · AppState (données)
```

Règle structurante : **l'UI ne parle jamais au réseau**. Elle passe par
`AppState`, qui passe par `AppRepository`. Basculer entre données simulées et
API réelle ne change qu'une ligne de `main.dart`.

### Contrat d'API — pièges connus

- Réponses en `snake_case` ; les montants sont des **chaînes** à 2 décimales
  (`"25000.00"`), jamais des nombres.
- `Invoice.Status` sérialise `due` / `paid`, alors que `Transaction.Status`
  utilise `valide` / `en_cours` / `suspect` / `paye` / `echoue`. Vocabulaires
  distincts malgré la ressemblance.
- `POST /auth/toggle-security/` n'accepte que les noms de colonnes
  (`pin_enabled`…). `ApiAppRepository` traduit depuis le camelCase de l'UI.
- Erreurs : `{"detail": "..."}` (métier) ou `{"champ": ["..."]}` (validation).

## Limites connues

- Le code PIN (`1234`) et l'OTP (`123456`) sont **codés en dur côté client** :
  le backend ne vérifie aucun secret, `pin_enabled` n'est qu'un booléen.
- Le KYC est purement informatif — aucun envoi de justificatif côté API.
- Le backend ne produit jamais de transaction `transfer_in` : un destinataire
  ne voit donc jamais arriver un virement.
- Les services rapides du tableau de bord sont une constante client.
- Application testée sur Flutter web uniquement ; Android/iOS restent à valider.
