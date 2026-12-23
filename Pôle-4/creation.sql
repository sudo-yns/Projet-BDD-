/*HAKOBYAN Ashot-David*/

DROP TABLE IF EXISTS stat_joueur_match;
DROP TABLE IF EXISTS sanction;


CREATE TABLE stat_joueur_match(
  id INT UNSIGNED AUTO_INCREMENT,
  id_match INT UNSIGNED NOT NULL,
  id_joueur INT UNSIGNED NOT NULL,
  nb_buts INT UNSIGNED NOT NULL DEFAULT 0,
  nb_passes_decisives INT UNSIGNED NOT NULL DEFAULT 0,
  est_titulaire BOOLEAN NOT NULL DEFAULT FALSE,
  PRIMARY KEY(id),
  CONSTRAINT fk_stat_joueur_match_id_match_match_foot_id
    FOREIGN KEY (id_match) REFERENCES match_foot(id),
  CONSTRAINT fk_stat_joueur_match_id_joueur_joueur_id
    FOREIGN KEY (id_joueur) REFERENCES joueur(id),
  CONSTRAINT chk_stat_joueur_match_nb_buts CHECK (nb_buts >= 0),
  CONSTRAINT chk_stat_joueur_match_nb_passes_decisives CHECK (nb_passes_decisives >= 0),
  CONSTRAINT unq_stat_joueur_match_id_match_id_joueur UNIQUE (id_match, id_joueur)
);

CREATE TABLE sanction (
  id INT UNSIGNED AUTO_INCREMENT,
  type VARCHAR(255) NOT NULL,
  date_debut DATE NOT NULL,
  date_fin DATE NOT NULL,
  motif VARCHAR(255) NOT NULL,
  id_joueur INT UNSIGNED NOT NULL,
  id_match INT UNSIGNED NOT NULL,
  PRIMARY KEY(id),
  CONSTRAINT fk_sanction_id_joueur_joueur_id
    FOREIGN KEY (id_joueur) REFERENCES joueur(id),
  CONSTRAINT fk_sanction_id_match_match_foot_id
    FOREIGN KEY (id_match) REFERENCES match_foot(id),

  CONSTRAINT chk_sanction_type CHECK (type IN ('Carton_Jaune', 'Carton_Rouge','Suspension')),
  CONSTRAINT chk_sanction_date_debut_sanction_date_fin_sanction CHECK (date_fin >= date_debut),
  INDEX idx_sanction_id_joueur_type (id_joueur, type)
);