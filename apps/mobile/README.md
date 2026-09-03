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

### Depuis Android Studio (émulateur Android)

Le projet Flutter est déjà importé sous `apps/mobile`. Une fois ouvert :

1. **Prérequis Android Studio** : installer les plugins **Flutter** *et* **Dart**
   (Settings → Plugins), puis renseigner le chemin du SDK Flutter dans
   Settings → Languages & Frameworks → Flutter.
2. **Créer un émulateur** : Tools → Device Manager → *Create device*, choisir
   un profil (Pixel 6/7 fonctionne bien), démarrer l'AVD.
3. **Vérifier la configuration de lancement** : dans la barre d'outils, une
   run configuration `main.dart` est proposée automatiquement — sélectionner
   l'émulateur comme cible.
4. **Lancer le backend** : depuis un terminal *à côté* :

   ```bash
   cd ../backend-spring && ./mvnw spring-boot:run
   ```

   (Toute machine partage `localhost:8001` avec l'émulateur via `10.0.2.2`.)
5. **Renseigner l'URL de l'API pour l'émulateur** : dans la run
   configuration Flutter, ouvrir *Edit configurations…*, et ajouter dans
   *Additional run args* :

   ```
   --dart-define=API_BASE_URL=http://10.0.2.2:8001/api
   ```

   `localhost` désigne l'émulateur lui-même, `10.0.2.2` désigne la machine
   hôte. Sans ce paramètre l'appli tourne mais aucun appel réseau n'aboutit.
6. **Cliquer ▶ Run** ou **🐞 Debug**. Le hot reload d'Android Studio (⚡)
   fonctionne comme d'habitude ; ⚡⚡ fait un hot restart.

### Avec le vrai backend (ligne de commande)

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

> **CORS.** Le backend accepte désormais toute origine par défaut
> (`app.cors.allowed-origins=*`) — utile en dev pour Flutter web et
> l'émulateur Android. Verrouillez `CORS_ALLOWED_ORIGINS` en production.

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
- `POST /invoices/{id}/pay/` accepte un `{method}` optionnel. Omettre le
  corps (ou envoyer `"Solde easyExchange"`) débite le portefeuille comme
  auparavant ; toute autre valeur est un paiement externe qui laisse le
  solde intact.
- `account_type` vaut `"personal"` par défaut ; `"business"` exige
  `company_name`. Les endpoints `/api/api-keys/` et `/api/team/` existent
  pour toute session, mais l'UI ne les expose qu'aux comptes entreprise.
- `POST /api/api-keys/` renvoie la clé en clair **une seule fois** — la
  réponse `list` renvoie ensuite uniquement la forme masquée.

## Limites connues

- Le code PIN (`1234`) et l'OTP (`123456`) sont **codés en dur côté client** :
  le backend ne vérifie aucun secret, `pin_enabled` n'est qu'un booléen.
- Le KYC est purement informatif — aucun envoi de justificatif côté API.
- Le backend ne produit jamais de transaction `transfer_in` : un destinataire
  ne voit donc jamais arriver un virement.
- Les services rapides du tableau de bord sont une constante client.
- Testé sur Flutter web et via `flutter test` ; iOS reste à valider sur un
  vrai appareil, mais Android tourne correctement en émulateur (voir la
  section Android Studio ci-dessus).
