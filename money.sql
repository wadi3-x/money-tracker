
DROP DATABASE IF EXISTS money_tracker;
CREATE DATABASE money_tracker;
USE money_tracker;

CREATE TABLE categories (
  id          INT AUTO_INCREMENT PRIMARY KEY,
  name        VARCHAR(50) NOT NULL UNIQUE,
  description VARCHAR(255)
);

CREATE TABLE transactions (
  id               INT AUTO_INCREMENT PRIMARY KEY,
  amount           DECIMAL(10,2) NOT NULL CHECK (amount > 0),
  description      VARCHAR(255) NOT NULL,
  type             ENUM('income', 'expense') NOT NULL,
  transaction_date DATE NOT NULL,
  category_id      INT NOT NULL,
  FOREIGN KEY (category_id) REFERENCES categories(id)
);


INSERT INTO categories (name, description) VALUES
  ('Alimentation', 'Courses et restaurants'), 
  ('Transport',    'Essence, bus, taxi'),
  ('Logement',     'Loyer et factures'),
  ('Santé',        'Médecin et pharmacie'),
  ('Salaire',      'Revenus du travail'),
  ('Loisirs',      'Sorties et abonnements');


INSERT INTO transactions (amount, description, type, transaction_date, category_id) VALUES
 
  (6000.00, 'Salaire octobre',        'income',  '2026-10-01', 5),
  (2500.00, 'Loyer octobre',          'expense', '2026-10-02', 3),
  (420.00,  'Courses du mois',        'expense', '2026-10-05', 1),
  (200.00,  'Essence',                'expense', '2026-10-08', 2),
  (150.00,  'Cinéma et sortie',       'expense', '2026-10-12', 6),
  (300.00,  'Pharmacie',              'expense', '2026-10-15', 4),
  (800.00,  'Prime exceptionnelle',   'income',  '2026-10-20', 5),
  (90.00,   'Abonnement Netflix',     'expense', '2026-10-25', 6),
  (260.00,  'Courses supermarché',    'expense', '2026-10-28', 1),
  (180.00,  'Facture électricité',    'expense', '2026-10-30', 3),
 
  (6000.00, 'Salaire novembre',       'income',  '2026-11-01', 5),
  (2500.00, 'Loyer novembre',         'expense', '2026-11-02', 3),
  (380.00,  'Courses du mois',        'expense', '2026-11-04', 1),
  (220.00,  'Essence',                'expense', '2026-11-07', 2),
  (600.00,  'Consultation médecin',   'expense', '2026-11-10', 4),
  (450.00,  'Restaurant famille',     'expense', '2026-11-14', 6),
  (1000.00, 'Travail freelance',      'income',  '2026-11-18', 5),
  (75.00,   'Ticket de bus',          'expense', '2026-11-20', 2),
  (310.00,  'Courses supermarché',    'expense', '2026-11-25', 1),
  (200.00,  'Facture internet',       'expense', '2026-11-28', 3),
 
  (6000.00, 'Salaire décembre',       'income',  '2026-12-01', 5),
  (2500.00, 'Loyer décembre',         'expense', '2026-12-02', 3),
  (350.50,  'Courses',                'expense', '2026-12-04', 1),
  (250.00,  'Essence',                'expense', '2026-12-06', 2),
  (700.00,  'Cadeaux de fin d''année','expense', '2026-12-10', 6),
  (120.00,  'Médicaments',            'expense', '2026-12-12', 4),
  (500.00,  'Vente objet occasion',   'income',  '2026-12-13', 5),
  (95.00,   'Taxi',                   'expense', '2026-12-14', 2),
  (400.00,  'Courses fêtes',          'expense', '2026-12-15', 1),
  (160.00,  'Facture eau',            'expense', '2026-12-15', 3);



SELECT * FROM transactions;
SELECT * FROM transactions WHERE type = 'income';
SELECT * FROM transactions WHERE type = 'expense';
SELECT * FROM transactions WHERE amount > 500;
SELECT * FROM transactions WHERE transaction_date BETWEEN '2026-11-01' AND '2026-11-30';
SELECT * FROM transactions WHERE category_id = 2;
SELECT * FROM transactions WHERE description LIKE '%Courses%';
SELECT * FROM transactions ORDER BY transaction_date DESC;
SELECT * FROM transactions ORDER BY amount DESC;
SELECT * FROM transactions ORDER BY amount DESC LIMIT 5;
SELECT * FROM transactions ORDER BY transaction_date DESC, id DESC LIMIT 10;

SELECT SUM(amount) AS total_revenus
FROM transactions
WHERE type = 'income';

SELECT SUM(amount) AS total_depenses
FROM transactions
WHERE type = 'expense';

SELECT
  (SELECT SUM(amount) FROM transactions WHERE type = 'income') -
  (SELECT SUM(amount) FROM transactions WHERE type = 'expense') AS solde;

SELECT COUNT(*) AS total_transactions
FROM transactions;

SELECT AVG(amount) AS moyenne_depenses
FROM transactions
WHERE type = 'expense';

SELECT MAX(amount) AS depense_max
FROM transactions
WHERE type = 'expense';

SELECT MIN(amount) AS depense_min
FROM transactions
WHERE type = 'expense';

SELECT SUM(amount) AS depenses_novembre
FROM transactions
WHERE type = 'expense'
  AND transaction_date BETWEEN '2026-11-01' AND '2026-11-30';

SELECT SUM(amount) AS revenus_novembre
FROM transactions
WHERE type = 'income'
  AND transaction_date BETWEEN '2026-11-01' AND '2026-11-30';
