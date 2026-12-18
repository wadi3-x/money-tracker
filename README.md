# Money Tracker — environnement MySQL de développement

Environnement Docker Compose reproductible pour exécuter le schéma
`money_tracker`, jouer les données initiales et vérifier les requêtes SQL
directement depuis le terminal.

## Contenu du projet

```text
money-tracker-0/
├── docker-compose.yml          # MySQL 8.4 + volume persistant + healthcheck
├── .env                        # secrets locaux (ignoré par Git)
├── .env.example                # modèle versionnable
├── .gitignore
├── money.sql                   # fichier d'origine, conservé intact
├── database/
│   ├── money.sql               # schéma + données initiales (exécuté au 1er démarrage)
│   ├── queries.sql             # SELECT, JOIN, SUM, COUNT, AVG, GROUP BY, tests UPDATE/DELETE
│   └── integrity-tests.sql     # tests volontairement en erreur (FK 1452 / 1451)
├── scripts/
│   └── money.sh                # lanceur : up, queries, fk, shell, backup, etc.
├── .vscode/
│   ├── tasks.json              # tâches VS Code (Ctrl+Shift+B)
│   └── settings.json           # connexion SQLTools vers MySQL
└── README.md
```

### Différences entre `money.sql` et `database/money.sql`

Le fichier d'origine `money.sql` est **conservé tel quel**. La copie
`database/money.sql` est la version utilisée par Docker :

- `DROP DATABASE IF EXISTS` a été retiré pour ne jamais effacer le volume
  persistant ;
- `CREATE DATABASE` et `CREATE TABLE` utilisent `IF NOT EXISTS` ;
- le charset `utf8mb4` est explicite ;
- les `SELECT`, `UPDATE` et `DELETE` de démonstration ont été déplacés vers
  `database/queries.sql`.

Aucune donnée originale n'a été supprimée.

> **Attention** : ne lancez pas `money.sql` (à la racine) dans le conteneur.
> Il contient `DROP DATABASE money_tracker` et effacerait les données.
> Le fichier prévu pour l'environnement est `database/money.sql`.

## Prérequis

- Docker Engine avec le plugin Compose (`docker compose version`) ;
- ou Podman rootless + le client Docker Compose (voir la section Podman).

## Démarrage rapide

> **Sur cette machine**, le socket Docker système n'est pas accessible à
> l'utilisateur `wadie`. Avant les commandes ci-dessous, utilisez Podman
> rootless :
>
> ```bash
> systemctl --user enable --now podman.socket
> export DOCKER_HOST="unix:///run/user/${UID}/podman/podman.sock"
> ```
>
> Avec un accès Docker système classique, ces deux lignes sont inutiles.

Depuis le dossier du projet :

```bash
cd /home/wadie/Work/money-tracker-0

# Les valeurs par défaut sont déjà dans .env.
# Pour repartir du modèle : cp .env.example .env

docker compose up -d
docker compose ps
```

Le premier démarrage télécharge `mysql:8.4`, crée la base `money_tracker`,
puis exécute automatiquement `database/money.sql`. Attendez que le service
soit `healthy` :

```bash
until [ "$(docker inspect -f '{{.State.Health.Status}}' money-tracker-mysql-84 2>/dev/null)" = "healthy" ]; do
  sleep 2
done
docker compose ps
```

Selon le backend (Docker ou Podman), `docker compose ps` peut afficher
seulement `Up` ; la commande `docker inspect` ci-dessus donne l'état de santé
réel.

Afficher les journaux d'initialisation :

```bash
docker compose logs -f mysql
```

## Exécuter les requêtes depuis VS Code

Le projet contient des tâches prêtes à l'emploi dans `.vscode/tasks.json`.
Le script `scripts/money.sh` détecte automatiquement Docker ou Podman.

- **`Ctrl+Shift+B`** : lance MySQL puis exécute `database/queries.sql`
  (tâche de build par défaut).
- **`Ctrl+Shift+P`** → `Tasks: Run Task` : choisir une tâche précise.
- **Terminal intégré** : `./scripts/money.sh queries`.

Tâches disponibles :

| Tâche VS Code | Commande équivalente |
| --- | --- |
| Money Tracker: démarrer MySQL | `./scripts/money.sh up` |
| Money Tracker: exécuter queries.sql | `./scripts/money.sh queries` |
| Money Tracker: tester les clés étrangères | `./scripts/money.sh fk` |
| Money Tracker: shell MySQL | `./scripts/money.sh shell` |
| Money Tracker: état du conteneur | `./scripts/money.sh status` |
| Money Tracker: sauvegarder la base | `./scripts/money.sh backup` |
| Money Tracker: arrêter MySQL | `./scripts/money.sh down` |

Pour écrire du SQL librement, lance la tâche **shell MySQL** ou :

```bash
./scripts/money.sh shell
```

Puis, dans l'invite MySQL :

```sql
SELECT * FROM transactions;
SELECT SUM(CASE WHEN type = 'revenu' THEN montant ELSE -montant END) AS solde
FROM transactions;
exit
```

### Connexion MySQL dans VS Code avec Database Client

L'extension **Database Client** (`cweijan.vscode-database-client2`) enregistre
ses propres connexions : elle ne lit pas la section `sqltools.connections` de
`.vscode/settings.json` (celle-ci est réservée à SQLTools). Il faut donc créer
la connexion une fois dans son interface :

1. Recharge la fenêtre VS Code : `Ctrl+Shift+P` → `Developer: Reload Window`.
2. Ouvre l'icône **Database** (cylindre) dans la barre latérale.
3. Clique sur le bouton **`+`** puis choisis **MySQL**.
4. Renseigne les valeurs suivantes puis clique sur **Connect** :

| Paramètre | Valeur |
| --- | --- |
| Name | `Money Tracker (MySQL 8.4)` |
| Host / Server | `127.0.0.1` |
| Port | `3307` (pas `3306`) |
| Username | `money_app` |
| Password | celui de `MYSQL_PASSWORD` dans `.env` (`app_dev_money_2026`) |
| Database | `money_tracker` |
| SSL | désactivé (local) |

5. Dans l'arbre de la connexion, ouvre `money_tracker` → `transactions` pour
   voir les données, ou clique sur **Open Query** pour écrire du SQL et
   l'exécuter avec `Ctrl+Enter` (sélection ou curseur) ou
   `Ctrl+Shift+Enter` (tout le fichier).

Si la connexion échoue avec `ECONNREFUSED`, le conteneur n'est pas démarré :
lance `./scripts/money.sh up` puis vérifie avec `./scripts/money.sh status`
(`santé=healthy`).

### Connexion MySQL dans VS Code avec SQLTools

L'extension **SQL Server (`ms-mssql.mssql`)** ne fonctionne qu'avec Microsoft
SQL Server : elle utilise le port `1433` et le protocole TDS. Elle ne peut pas
se connecter à MySQL. L'erreur `provider: TCP Provider, error: 35` sur
`sql server:1433` est donc normale.

Les extensions **SQLTools** et **SQLTools MySQL/MariaDB** sont installées, et
le profil de connexion est déjà dans `.vscode/settings.json` :

| Paramètre | Valeur |
| --- | --- |
| Nom | `Money Tracker (MySQL 8.4)` |
| Driver | `MySQL` |
| Serveur | `127.0.0.1` |
| Port | `3307` |
| Base | `money_tracker` |
| Utilisateur | `money_app` |
| Mot de passe | celui de `MYSQL_PASSWORD` dans `.env` |
| SSL | désactivé (local) |

Marche à suivre :

1. Recharge la fenêtre VS Code : `Ctrl+Shift+P` → `Developer: Reload Window`.
2. Ouvre l'icône **SQLTools** dans la barre latérale.
3. Clique sur **Money Tracker (MySQL 8.4)** puis sur **Connect**.
4. Saisis le mot de passe contenu dans `.env` (`MYSQL_PASSWORD`).
5. Ouvre un fichier `.sql`, sélectionne une requête et utilise
   `Ctrl+E` puis `Ctrl+E` pour l'exécuter.

Le profil utilise `askForPassword` : le mot de passe n'est pas stocké en clair
dans le fichier de configuration.

Si la connexion n'apparaît pas, vérifie que le conteneur est `healthy` :

```bash
./scripts/money.sh status
```

## Exécuter les requêtes de vérification

`database/queries.sql` contient les vérifications de structure (tables,
colonnes, clés primaires, clés étrangères) et les requêtes de calcul :

```bash
docker compose exec -T mysql \
  sh -c 'exec mysql -uroot -p"$MYSQL_ROOT_PASSWORD" money_tracker' \
  < database/queries.sql
```

Les sections `UPDATE` et `DELETE` sont entourées de
`START TRANSACTION; ... ROLLBACK;`. Elles sont donc réellement exécutées,
puis annulées : les 3 transactions initiales restent intactes.

> L'avertissement `Using a password on the command line interface can be
> insecure` est normal : le mot de passe est passé à `mysql` dans le
> conteneur. Il n'indique pas une erreur SQL.

### Ouvrir un shell MySQL interactif

```bash
docker compose exec mysql \
  sh -c 'exec mysql -uroot -p"$MYSQL_ROOT_PASSWORD" money_tracker'
```

### Se connecter depuis l'hôte

Le port exposé est `3307` (modifiable via `MYSQL_PORT` dans `.env`).
Il est publié uniquement sur `127.0.0.1`, donc pas accessible depuis le
réseau local. L'utilisateur applicatif `money_app` est créé par l'image
MySQL :

```bash
set -a; . ./.env; set +a

mysql --protocol=TCP -h 127.0.0.1 -P "${MYSQL_PORT}" \
  -u "${MYSQL_USER}" -p"${MYSQL_PASSWORD}" "${MYSQL_DATABASE}"
```

Le client `mysql` doit être installé sur l'hôte. Sinon, utilisez
`docker compose exec` ci-dessus.

## Tester l'intégrité des clés étrangères

Ces tests sont **volontairement invalides** : ils doivent produire les
erreurs `1452` et `1451`. `--force` permet au client de continuer, et le
`ROLLBACK` final garantit qu'aucune donnée ne reste modifiée.

```bash
docker compose exec -T mysql \
  sh -c 'exec mysql --force -uroot -p"$MYSQL_ROOT_PASSWORD" money_tracker' \
  < database/integrity-tests.sql
```

Résultat attendu :

- insertion avec `utilisateur_id = 99999` → erreur
  `Cannot add or update a child row: a foreign key constraint fails`
  (code 1452) ;
- suppression de l'utilisateur `1` → erreur
  `Cannot delete or update a parent row: a foreign key constraint fails`
  (code 1451) ;
- après `ROLLBACK` : `nb_utilisateurs = 1`, `nb_transactions = 3`.

## Commandes utiles

```bash
# État et santé du conteneur
docker compose ps

# Journaux
docker compose logs --tail=50 mysql

# Arrêter sans perdre les données
docker compose stop

# Redémarrer
docker compose start

# Arrêter et supprimer le conteneur/réseau (le volume est conservé)
docker compose down

# Supprimer AUSSI les données (action destructive)
docker compose down -v

# Sauvegarde SQL
mkdir -p backups
docker compose exec -T mysql \
  sh -c 'exec mysqldump -uroot -p"$MYSQL_ROOT_PASSWORD" --databases money_tracker' \
  > "backups/money_tracker_$(date +%F_%H-%M-%S).sql"
```

Le volume s'appelle `money_tracker_mysql_data`. Il survit à
`docker compose down` et n'est supprimé que par `docker compose down -v` ou
`docker volume rm money_tracker_mysql_data`.

## Réinitialiser la base

À utiliser uniquement si vous acceptez de perdre les données du volume :

```bash
docker compose down -v
docker compose up -d
```

Le script `database/money.sql` sera rejoué sur le volume vide.

## Podman rootless (environnement actuel)

Sur cette machine, le démon Docker est actif mais l'utilisateur
`wadie` n'appartient pas au groupe `docker`. Podman rootless expose une API
compatible Docker et a été utilisé pour exécuter réellement MySQL :

```bash
systemctl --user enable --now podman.socket

export DOCKER_HOST="unix:///run/user/${UID}/podman/podman.sock"

cd /home/wadie/Work/money-tracker-0
docker compose up -d
docker compose ps
```

Les commandes `docker compose exec ...` du reste du README fonctionnent de
la même façon avec ce `DOCKER_HOST`.

> Les données Docker et Podman sont stockées dans des espaces séparés.
> Si tu passes d'un backend à l'autre, le conteneur utilisera le volume de
> ce backend (initialisé depuis `database/money.sql` s'il est vide).

Pour revenir au démon Docker système (nécessite le mot de passe sudo) :

```bash
sudo usermod -aG docker "$USER"
newgrp docker
# puis rouvrir la session et retirer DOCKER_HOST
```

## Dépannage

### `permission denied ... /var/run/docker.sock`

L'utilisateur n'est pas dans le groupe `docker`. Deux options :

1. utiliser Podman rootless comme ci-dessus ;
2. ajouter l'utilisateur au groupe `docker` puis rouvrir la session.

### Le port 3307 est déjà utilisé

Un ancien conteneur `money-tracker-mysql` (MySQL 8.0, arrêté) existe encore
sur cette machine ; il n'a pas été supprimé. S'il est démarré, arrêtez-le :

```bash
docker stop money-tracker-mysql
```

Ou changez le port dans `.env` :

```dotenv
MYSQL_PORT=3308
```

puis :

```bash
docker compose up -d
```

### Le journal affiche `root@localhost is created with an empty password`

Ce message vient du serveur temporaire utilisé par l'image MySQL pendant
l'initialisation. Le mot de passe root est défini ensuite à partir de
`MYSQL_ROOT_PASSWORD`. Ce n'est pas une erreur.

### Les données initiales n'apparaissent pas

Le script d'initialisation ne s'exécute que sur un volume vide. Vérifiez les
journaux, puis réinitialisez le volume si nécessaire :

```bash
docker compose logs mysql
docker compose down -v
docker compose up -d
```

### `ERROR 2002` / conteneur non prêt

Attendez le statut `healthy` avec
`docker inspect -f '{{.State.Health.Status}}' money-tracker-mysql-84`, ou
consultez `docker compose logs mysql`.

## Sécurité

- `.env` contient des mots de passe de développement et est ignoré par Git.
- Les valeurs fournies sont uniquement destinées à un usage local.
- En production, utilisez des secrets dédiés, un utilisateur MySQL à
  privilèges limités et n'exposez jamais le port MySQL publiquement.

## Résultats de vérification

Vérifications exécutées le **15 décembre 2026** dans cet environnement.

Le conteneur a été lancé avec le client Docker Compose `5.8.1` et le backend
Podman rootless `6.2.1` (socket compatible Docker), car l'utilisateur
`wadie` n'a pas accès au socket Docker système. L'image et le comportement
MySQL sont bien ceux de `mysql:8.4`.

| Vérification | Résultat obtenu |
| --- | --- |
| `docker compose config` | configuration valide |
| Tâches VS Code | `.vscode/tasks.json` validé ; tâche par défaut = `queries.sql` |
| SQLTools | extensions installées, profil `Money Tracker (MySQL 8.4)` configuré, mot de passe demandé à la connexion |
| Lanceur `scripts/money.sh` | `status`, `queries`, `fk`, `backup`, `down`/`up` testés, avec détection automatique de Podman |
| Démarrage | conteneur `money-tracker-mysql-84` `healthy` |
| Image / version | MySQL `8.4.13` (image `mysql:8.4`) |
| Charset / collation | `utf8mb4` / `utf8mb4_0900_ai_ci` |
| Tables | `transactions`, `utilisateur` |
| Colonnes | 3 pour `utilisateur`, 7 pour `transactions` |
| Clés primaires | `utilisateur.id`, `transactions.id` (`auto_increment`) |
| Clé étrangère | `transactions.utilisateur_id` → `utilisateur.id` |
| Données initiales | 1 utilisateur, 3 transactions |
| SELECT simple | 3 lignes, tri par date décroissante |
| JOIN | 3 lignes |
| COUNT / SUM / AVG | 3 transactions, 3 catégories, revenus `6000.00`, dépenses `2850.50`, solde `3149.50`, moyenne `2950.17` |
| GROUP BY | Salaire `6000.00` ; Loyer `2500.00` ; Alimentation `350.50` |
| UPDATE + ROLLBACK | `350.50` → `380.00` → `350.50` |
| DELETE + ROLLBACK | 3 → 2 → 3 transactions |
| FK invalide (INSERT) | erreur `1452` observée |
| FK invalide (DELETE parent) | erreur `1451` observée |
| Contrôle après rollback | 1 utilisateur, 3 transactions |
| Port hôte | `127.0.0.1:3307` accessible avec `money_app` |
| Persistance `down`/`up` | 3 transactions, solde `3149.50` |
| Intégrité physique | `CHECK TABLE` : `OK` pour `utilisateur` et `transactions` |
| `money.sql` d'origine | exécuté avec succès dans une base jetable (nom remplacé par `money_tracker_orig_test`), puis base supprimée ; `money_tracker` intacte |
| `mysqldump` | sauvegarde générée avec succès (2 tables) |

`database/queries.sql` s'exécute avec le code de sortie `0`.
Le seul message sur stderr est l'avertissement habituel de MySQL concernant
le mot de passe passé en ligne de commande ; il n'indique pas une erreur.

