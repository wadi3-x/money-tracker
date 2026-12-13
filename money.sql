
DROP DATABASE IF EXISTS money_tracker;
CREATE DATABASE money_tracker;
USE money_tracker;

CREATE TABLE utilisateur (
  id    INT AUTO_INCREMENT PRIMARY KEY,
  nom   VARCHAR(100) NOT NULL,
  email VARCHAR(150) NOT NULL UNIQUE
);

CREATE TABLE transactions (
  id               INT AUTO_INCREMENT PRIMARY KEY,
  utilisateur_id   INT NOT NULL,
  type             ENUM('revenu', 'depense') NOT NULL,
  categorie        VARCHAR(50) NOT NULL,
  montant          DECIMAL(10,2) NOT NULL,
  description      VARCHAR(255),
  date_transaction DATE NOT NULL,
  FOREIGN KEY (utilisateur_id) REFERENCES utilisateur(id)
);


INSERT INTO utilisateur (nom, email) VALUES ('Wadie', 'wadie@mail.com');

INSERT INTO transactions (utilisateur_id, type, categorie, montant, description, date_transaction) VALUES
  (1, 'revenu',  'Salaire',      6000.00, 'Salaire décembre', '2026-12-01'),
  (1, 'depense', 'Loyer',        2500.00, 'Loyer décembre',   '2026-12-02'),
  (1, 'depense', 'Alimentation',  350.50, 'Courses',          '2026-12-04');


SELECT * FROM transactions
WHERE utilisateur_id = 1
ORDER BY date_transaction DESC;


SELECT SUM(CASE WHEN type = 'revenu' THEN montant ELSE -montant END) AS solde
FROM transactions
WHERE utilisateur_id = 1;


SELECT categorie, SUM(montant) AS total
FROM transactions
WHERE utilisateur_id = 1 AND type = 'depense'
GROUP BY categorie;


UPDATE transactions SET montant = 380.00 WHERE id = 3;


DELETE FROM transactions WHERE id = 3;