-- ============================================================================
-- Money Tracker — Requêtes de lecture, d'agrégation et tests DML
-- ----------------------------------------------------------------------------
-- Prérequis : database/money.sql a déjà été exécuté.
--
-- Exécution :
--   docker compose exec -T mysql \
--     sh -c 'exec mysql -uroot -p"$MYSQL_ROOT_PASSWORD" money_tracker' \
--     < database/queries.sql
--
-- Les sections UPDATE et DELETE sont exécutées dans des transactions
-- terminées par ROLLBACK : les données initiales sont toujours restaurées.
-- Le fichier peut donc être relancé sans risque.
-- ============================================================================

USE money_tracker;

SET NAMES utf8mb4;

-- ----------------------------------------------------------------------------
-- 1. Vérification de la structure
-- ----------------------------------------------------------------------------
SELECT '=== 1. TABLES ===' AS section;

SHOW TABLES;

SELECT '=== 2. COLONNES ===' AS section;

SELECT
  table_name,
  ordinal_position AS position,
  column_name,
  column_type,
  is_nullable,
  column_key,
  extra,
  column_default
FROM information_schema.columns
WHERE table_schema = DATABASE()
ORDER BY table_name, ordinal_position;

SELECT '=== 3. CLÉS PRIMAIRES ===' AS section;

SELECT
  tc.table_name,
  tc.constraint_name,
  kcu.column_name
FROM information_schema.table_constraints AS tc
JOIN information_schema.key_column_usage AS kcu
  ON kcu.constraint_schema = tc.constraint_schema
 AND kcu.constraint_name = tc.constraint_name
 AND kcu.table_name = tc.table_name
WHERE tc.table_schema = DATABASE()
  AND tc.constraint_type = 'PRIMARY KEY'
ORDER BY tc.table_name, kcu.ordinal_position;

SELECT '=== 4. CLÉS ÉTRANGÈRES ===' AS section;

SELECT
  kcu.table_name AS table_source,
  kcu.column_name AS colonne_source,
  kcu.referenced_table_name AS table_cible,
  kcu.referenced_column_name AS colonne_cible,
  rc.update_rule,
  rc.delete_rule
FROM information_schema.key_column_usage AS kcu
JOIN information_schema.referential_constraints AS rc
  ON rc.constraint_schema = kcu.constraint_schema
 AND rc.constraint_name = kcu.constraint_name
WHERE kcu.table_schema = DATABASE()
  AND kcu.referenced_table_name IS NOT NULL
ORDER BY kcu.table_name, kcu.column_name;

SELECT '=== 5. DÉFINITION DES TABLES ===' AS section;

SHOW CREATE TABLE utilisateur;
SHOW CREATE TABLE transactions;

-- ----------------------------------------------------------------------------
-- 2. SELECT simple avec filtre et tri
-- ----------------------------------------------------------------------------
SELECT '=== 6. SELECT SIMPLE ===' AS section;

SELECT
  id,
  type,
  categorie,
  montant,
  description,
  date_transaction
FROM transactions
WHERE utilisateur_id = 1
ORDER BY date_transaction DESC, id DESC;

-- ----------------------------------------------------------------------------
-- 3. JOIN
-- ----------------------------------------------------------------------------
SELECT '=== 7. JOIN UTILISATEUR / TRANSACTIONS ===' AS section;

SELECT
  u.id AS utilisateur_id,
  u.nom,
  u.email,
  t.id AS transaction_id,
  t.type,
  t.categorie,
  t.montant,
  t.date_transaction
FROM utilisateur AS u
JOIN transactions AS t
  ON t.utilisateur_id = u.id
ORDER BY t.date_transaction, t.id;

SELECT '=== 8. LEFT JOIN + COUNT + SUM PAR UTILISATEUR ===' AS section;

SELECT
  u.id,
  u.nom,
  COUNT(t.id) AS nb_transactions,
  COALESCE(
    SUM(CASE WHEN t.type = 'revenu' THEN t.montant ELSE -t.montant END),
    0
  ) AS solde
FROM utilisateur AS u
LEFT JOIN transactions AS t
  ON t.utilisateur_id = u.id
GROUP BY u.id, u.nom
ORDER BY u.id;

-- ----------------------------------------------------------------------------
-- 4. Agrégats : SUM, COUNT, AVG, GROUP BY
-- ----------------------------------------------------------------------------
SELECT '=== 9. SUM / COUNT / AVG GLOBAUX ===' AS section;

SELECT
  COUNT(*) AS nb_transactions,
  COUNT(DISTINCT categorie) AS nb_categories,
  SUM(CASE WHEN type = 'revenu' THEN montant ELSE 0 END) AS total_revenus,
  SUM(CASE WHEN type = 'depense' THEN montant ELSE 0 END) AS total_depenses,
  SUM(CASE WHEN type = 'revenu' THEN montant ELSE -montant END) AS solde,
  ROUND(AVG(montant), 2) AS montant_moyen
FROM transactions
WHERE utilisateur_id = 1;

SELECT '=== 10. GROUP BY CATÉGORIE ===' AS section;

SELECT
  type,
  categorie,
  COUNT(*) AS nb,
  SUM(montant) AS total,
  ROUND(AVG(montant), 2) AS moyenne
FROM transactions
WHERE utilisateur_id = 1
GROUP BY type, categorie
ORDER BY type, total DESC;

-- ----------------------------------------------------------------------------
-- 5. Test UPDATE — transaction annulée
-- ----------------------------------------------------------------------------
SELECT '=== 11. TEST UPDATE (TRANSACTION + ROLLBACK) ===' AS section;

START TRANSACTION;

SELECT 'avant' AS etape, id, montant
FROM transactions
WHERE id = 3;

UPDATE transactions
SET montant = 380.00
WHERE id = 3;

SELECT 'après UPDATE (non validé)' AS etape, id, montant
FROM transactions
WHERE id = 3;

ROLLBACK;

SELECT 'après ROLLBACK (valeur initiale restaurée)' AS etape, id, montant
FROM transactions
WHERE id = 3;

-- ----------------------------------------------------------------------------
-- 6. Test DELETE — transaction annulée
-- ----------------------------------------------------------------------------
SELECT '=== 12. TEST DELETE (TRANSACTION + ROLLBACK) ===' AS section;

START TRANSACTION;

SELECT 'avant' AS etape, COUNT(*) AS nb_transactions
FROM transactions;

DELETE FROM transactions
WHERE id = 3;

SELECT 'après DELETE (non validé)' AS etape, COUNT(*) AS nb_transactions
FROM transactions;

ROLLBACK;

SELECT 'après ROLLBACK (données restaurées)' AS etape, COUNT(*) AS nb_transactions
FROM transactions;

-- ----------------------------------------------------------------------------
-- 7. État final : doit être identique à l'état initial
-- ----------------------------------------------------------------------------
SELECT '=== 13. ÉTAT FINAL ===' AS section;

SELECT
  id,
  utilisateur_id,
  type,
  categorie,
  montant,
  description,
  date_transaction
FROM transactions
ORDER BY id;

SELECT
  COUNT(*) AS nb_transactions,
  SUM(CASE WHEN type = 'revenu' THEN montant ELSE -montant END) AS solde
FROM transactions
WHERE utilisateur_id = 1;
