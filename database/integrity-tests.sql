-- ============================================================================
-- Money Tracker — Tests d'intégrité référentielle (doivent échouer)
-- ----------------------------------------------------------------------------
-- Ces deux opérations sont VOLONTAIREMENT invalides. Elles prouvent que :
--   - une transaction ne peut pas référencer un utilisateur inexistant (1452) ;
--   - un utilisateur référencé par des transactions ne peut pas être supprimé
--     (1451).
--
-- Exécution avec --force pour continuer malgré les erreurs attendues :
--   docker compose exec -T mysql \
--     sh -c 'exec mysql --force -uroot -p"$MYSQL_ROOT_PASSWORD" money_tracker' \
--     < database/integrity-tests.sql
--
-- Tout est annulé par ROLLBACK, même si une contrainte manquait.
-- ============================================================================

USE money_tracker;

SET NAMES utf8mb4;

START TRANSACTION;

SELECT '=== TEST 1 : FK inexistante, erreur 1452 attendue ===' AS section;

INSERT INTO transactions
  (utilisateur_id, type, categorie, montant, description, date_transaction)
VALUES
  (99999, 'depense', 'Test FK', 1.00, 'Utilisateur inexistant', '2026-12-15');

SELECT '=== TEST 2 : suppression utilisateur référencé, erreur 1451 attendue ===' AS section;

DELETE FROM utilisateur
WHERE id = 1;

ROLLBACK;

SELECT '=== CONTRÔLE APRÈS ROLLBACK ===' AS section;

SELECT
  (SELECT COUNT(*) FROM utilisateur) AS nb_utilisateurs,
  (SELECT COUNT(*) FROM transactions) AS nb_transactions;
