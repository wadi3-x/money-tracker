-- ============================================================================
-- Money Tracker — Schéma et données initiales
-- ----------------------------------------------------------------------------
-- Ce fichier est exécuté automatiquement par MySQL au premier démarrage,
-- quand le volume de données est vide.
--
-- Il contient uniquement :
--   1. la création de la base et des tables ;
--   2. les données initiales (1 utilisateur + 3 transactions).
--
-- Les requêtes de calcul, les tests UPDATE/DELETE et les vérifications sont
-- dans database/queries.sql. Ne relancez pas ce fichier sur une base déjà
-- initialisée : les INSERT créeraient des doublons.
--
-- Différence avec le money.sql d'origine (conservé à la racine) :
--   - DROP DATABASE a été retiré pour ne jamais effacer un volume persistant ;
--   - CREATE DATABASE/TABLE utilisent IF NOT EXISTS ;
--   - charset/collation utf8mb4 sont explicites.
-- ============================================================================

CREATE DATABASE IF NOT EXISTS money_tracker
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_0900_ai_ci;

USE money_tracker;

SET NAMES utf8mb4;

CREATE TABLE IF NOT EXISTS utilisateur (
  id    INT AUTO_INCREMENT PRIMARY KEY,
  nom   VARCHAR(100) NOT NULL,
  email VARCHAR(150) NOT NULL UNIQUE
) ENGINE=InnoDB
  DEFAULT CHARSET=utf8mb4
  COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE IF NOT EXISTS transactions (
  id               INT AUTO_INCREMENT PRIMARY KEY,
  utilisateur_id   INT NOT NULL,
  type             ENUM('revenu', 'depense') NOT NULL,
  categorie        VARCHAR(50) NOT NULL,
  montant          DECIMAL(10,2) NOT NULL,
  description      VARCHAR(255),
  date_transaction DATE NOT NULL,
  CONSTRAINT fk_transactions_utilisateur
    FOREIGN KEY (utilisateur_id) REFERENCES utilisateur(id)
) ENGINE=InnoDB
  DEFAULT CHARSET=utf8mb4
  COLLATE=utf8mb4_0900_ai_ci;

INSERT INTO utilisateur (nom, email) VALUES
  ('Wadie', 'wadie@mail.com');

INSERT INTO transactions
  (utilisateur_id, type, categorie, montant, description, date_transaction)
VALUES
  (1, 'revenu',  'Salaire',      6000.00, 'Salaire décembre', '2026-12-01'),
  (1, 'depense', 'Loyer',        2500.00, 'Loyer décembre',   '2026-12-02'),
  (1, 'depense', 'Alimentation',  350.50, 'Courses',          '2026-12-04');
