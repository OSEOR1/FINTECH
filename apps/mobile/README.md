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

Le projet Flutter est importé sous `apps/mobile`. Deux **run configurations**
sont déjà prêtes dans le sélecteur de la barre d'outils :

| Configuration | Ce qu'elle fait |
| --- | --- |
| **easyExchange (backend local)** | Pointe l'appli sur l'API Spring Boot de la machine hôte (`10.0.2.2:8001`). Démarrer le backend avant. |
| **easyExchange (données de démo)** | `USE_MOCK_DATA=true` : aucune requête réseau, pas d'écran de connexion. Pratique pour l'UI. |

Marche à suivre :

1. **Prérequis** : plugins **Flutter** *et* **Dart** installés (Settings →
   Plugins), chemin du SDK Flutter renseigné dans Settings → Languages &
   Frameworks → Flutter.
2. **Démarrer l'émulateur** : Tools → Device Manager → ▶ sur l'AVD (ou
   `flutter emulators --launch <id>` en ligne de commande).
3. **Démarrer le backend** (seulement pour la config « backend local ») :

   ```bash
   cd ../backend-spring && ./mvnw spring-boot:run
   ```

4. **Choisir la configuration** dans la barre d'outils, sélectionner
   l'émulateur comme cible, puis **▶ Run** ou **🐞 Debug**. Le hot reload
   (⚡) et le hot restart (⚡⚡) fonctionnent normalement.

> **Pourquoi `10.0.2.2` et pas `localhost` ?** Dans l'émulateur Android,
> `localhost` désigne l'émulateur lui-même ; `10.0.2.2` est son alias vers
> la machine hôte. Sans cela l'appli démarre mais aucun appel API n'aboutit.

Les fichiers de ces configurations sont dans `.idea/runConfigurations/`.
`.idea/` étant gitignoré, elles restent locales : à recréer (ou à copier)
sur un autre poste.

#### Versions Android

Le dossier `android/` a été aligné sur ce que génère Flutter 3.38 :
Gradle **8.14**, AGP **8.11.1**, Kotlin **2.2.20**, Java **17**. Le
gabarit d'origine (Gradle 8.3 / AGP 8.1 / Kotlin 1.8) ne compilait plus :
`flutter_tools` exige le plugin `kotlin-dsl` 4.1.0, livré à partir de
Gradle 8.9.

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
- `POST /invoices/{id}/pay/` accepte un `{method, pin}` optionnel :
  - corps omis ou `"Solde easyExchange"` → débite le compte actif (PIN requis) ;
  - `"Caisse — <nom>"` → débite cette caisse (PIN requis) ;
  - toute autre valeur → la facture est marquée réglée **hors easyExchange**,
    aucun argent ne bouge, et la ligne de journal est écrite à **0** (pas de
    PIN, puisqu'il n'y a rien à autoriser).
- `due_on` est une vraie date ISO (`AAAA-MM-JJ`). L'ancienne clé `due_date`
  reste servie en lecture pour compatibilité, mais c'est `due_on` qui fait foi.
- Toute opération qui déplace de l'argent exige un `pin` dans le corps. Il est
  haché en base et vérifié côté serveur, avec verrouillage après 5 essais.
- `X-Account-Id` choisit le compte visé. En son absence le serveur retombe sur
  le compte principal, ce qui garde les anciens clients fonctionnels.
- `GET /api/config/` sert les frais et les plafonds. Le client ne doit **jamais**
  en garder une copie en dur.
- `account_type` vaut `"personal"` par défaut ; `"business"` exige
  `company_name`. Les endpoints `/api/api-keys/` et `/api/team/` existent
  pour toute session, mais l'UI ne les expose qu'aux comptes entreprise.
- `POST /api/api-keys/` renvoie la clé en clair **une seule fois** — la
  réponse `list` renvoie ensuite uniquement la forme masquée.

## Comptes, sous-comptes et caisses

Le solde n'est plus une colonne sur `users` : il vit sur une entité `Account`,
dont le `kind` distingue trois usages.

| `kind` | Numéro de compte | Peut recevoir de l'extérieur | Usage |
| --- | --- | --- | --- |
| `main` | oui | oui | Le compte créé avec l'utilisateur. Un seul, jamais clôturable. |
| `sub` | oui | oui | Un second registre, avec son propre historique. |
| `jar` | **non** | **non** | Une enveloppe *à l'intérieur* de l'argent du compte. |

Le test qui sépare les deux dernières lignes : *est-ce que quelque chose hors
d'easyExchange peut y envoyer de l'argent ?* Oui → sous-compte. Non → caisse.

Conséquences structurantes :

- Un transfert entre deux comptes du même utilisateur (`POST /accounts/move/`)
  écrit **deux** lignes `MOVE`, masquées par défaut dans l'historique : c'est le
  même argent qui change de poche, ni revenu ni dépense.
- Clôturer un compte reverse d'abord son solde sur le principal. Aucun chemin
  ne doit laisser de l'argent sur une ligne devenue inaccessible.
- Les plafonds KYC sont **par utilisateur**, jamais par compte — sinon ouvrir
  des sous-comptes multiplierait le plafond journalier.
- Invariant à préserver : `somme(comptes) == somme(transactions)`. Le test e2e
  « the ledger reconciles with the balance » le vérifie.

> **Nommage.** « caisse » désigne déjà la caisse enregistreuse d'un commerçant
> dans l'écran Clés d'API (« Caisse boutique Lomé »). Si le mot doit servir
> officiellement aux enveloppes, il faudra trancher — *cagnotte* ou *enveloppe*
> évitent la collision.

## Limites connues

- Pas d'intégration facturier : l'utilisateur saisit lui-même ses factures.
- Pas de PSP : une facture réglée par carte est enregistrée comme *réglée hors
  easyExchange* (ligne à 0), pas comme un débit. C'est volontaire — écrire un
  débit qui n'a pas eu lieu désalignait le journal et le solde.
- Le KYC reste informatif : aucun envoi de justificatif côté API, et aucun
  endpoint pour monter de niveau. L'écran le dit désormais au lieu d'afficher
  un bouton sans effet.
- Le verrouillage du PIN après 5 essais est en mémoire : il se réinitialise au
  redémarrage du backend. À déplacer vers Redis le jour où il y a plus d'une
  instance.
- Les factures `receivable` se saisissent et se suivent, mais il n'y a pas
  encore de lien de paiement public à envoyer au client.
- Les services rapides du tableau de bord sont une constante client.
- Les notifications sont dérivées des données locales (factures en retard,
  échéances proches, mouvements du jour) — il n'y a pas de service push.
- Testé sur Flutter web et via `flutter test` ; iOS reste à valider sur un
  vrai appareil, mais Android tourne correctement en émulateur (voir la
  section Android Studio ci-dessus).

## Piège d'environnement : `SPRING_DATASOURCE_URL`

Cette machine a un `SPRING_DATASOURCE_URL` global qui pointe vers la base d'un
autre projet. Les variables d'environnement **priment** sur
`application.properties`, donc un `./mvnw spring-boot:run` nu se connecte à la
mauvaise base et Hibernate y crée ses tables. Toujours forcer l'URL :

```bash
SPRING_DATASOURCE_URL="jdbc:postgresql://localhost:5432/easyexchange" ./mvnw spring-boot:run
```
