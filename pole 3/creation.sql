
DROP TABLE IF EXISTS match_foot;
DROP TABLE IF EXISTS stade;
DROP TABLE IF EXISTS arbitre;

-- Damessonou KOMBATE
CREATE TABLE stade(
    id INT UNSIGNED AUTO_INCREMENT,
    nom varchar(100) NOT NULL,
    ville varchar(100) NOT NULL,
    type_surface varchar(100) NOT NULL,
    disponible BOOLEAN NOT NULL DEFAULT TRUE,
    PRIMARY KEY(id)
);
-- Damessonou KOMBATE
CREATE TABLE arbitre(
    id INT UNSIGNED AUTO_INCREMENT,
    nom varchar(100) NOT NULL,
    prenom varchar(100) NOT NULL,
    num_licence varchar(100) NOT NULL,
    niveau varchar(50) NOT NULL,
    est_en_activite BOOLEAN NOT NULL DEFAULT TRUE,
    PRIMARY KEY(id),
    CONSTRAINT unq_arbitre_num_licence UNIQUE (num_licence)
);
-- Damessonou KOMBATE
CREATE TABLE match_foot(
  id INT UNSIGNED AUTO_INCREMENT,
  date_heure DATETIME NOT NULL,
  duree TIME NOT NULL,
  score_dom INT UNSIGNED,
  score_ext INT UNSIGNED,
  statut ENUM('Planifie','Termine','Annule','Reporte') NOT NULL DEFAULT 'Planifie',
  id_competition INT UNSIGNED NOT NULL,
  id_equipe_dom  INT UNSIGNED NOT NULL,
  id_equipe_ext  INT UNSIGNED NOT NULL,
  id_stade INT UNSIGNED NOT NULL,
  id_arbitre INT UNSIGNED ,
  PRIMARY KEY(id),
  CONSTRAINT fk_match_foot_id_competition 
  FOREIGN KEY (id_competition) REFERENCES competition(id),

  CONSTRAINT fk_match_foot_id_equipe_dom
  FOREIGN KEY (id_equipe_dom) REFERENCES equipe(id),

  CONSTRAINT fk_match_foot_id_equipe_ext
  FOREIGN KEY (id_equipe_ext) REFERENCES equipe(id),

  CONSTRAINT fk_match_foot_id_stade
  FOREIGN KEY (id_stade) REFERENCES stade(id),

  CONSTRAINT fk_match_foot_id_arbitre
  FOREIGN KEY (id_arbitre) REFERENCES arbitre(id),

  CONSTRAINT chk_match_foot_id_equipe_dom_id_equipe_ext CHECK(id_equipe_dom <> id_equipe_ext),
  INDEX idx_match_foot_id_stade_date_heure (id_stade,date_heure),

  INDEX idx_match_foot_id_arbitre_date_heure (id_arbitre,date_heure)
);


