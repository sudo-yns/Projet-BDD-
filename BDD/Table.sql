DROP TABLE IF EXISTS sanction;
DROP TABLE IF EXISTS stat_joueur_match;
DROP TABLE IF EXISTS transfert;
DROP TABLE IF EXISTS match_foot;
DROP TABLE IF EXISTS inscription;
DROP TABLE IF EXISTS equipe;
DROP TABLE IF EXISTS joueur;
DROP TABLE IF EXISTS stade;
DROP TABLE IF EXISTS arbitre;
DROP TABLE IF EXISTS competition;


CREATE TABLE competition (
    id INT UNSIGNED AUTO_INCREMENT,
    Nom VARCHAR(100) NOT NULL,
    Saison VARCHAR(100) NOT NULL,
    Type VARCHAR(50) NOT NULL,
    Date_debut DATE NOT NULL,
    Date_fin DATE NOT NULL,
    PRIMARY KEY(id)
);

/* Samy Mehenni */
CREATE TABLE equipe (
    id INT AUTO_INCREMENT,
    nom VARCHAR(255) NOT NULL,
    ville VARCHAR(255) NOT NULL,
    couleur_maillot VARCHAR(255),
    date_creation DATE,
    PRIMARY KEY (id),
    CONSTRAINT unq_equipe_nom_ville UNIQUE (nom, ville)
);

CREATE TABLE inscription (
    id INT UNSIGNED AUTO_INCREMENT,
    id_competition INT UNSIGNED NOT NULL,
    id_equipe INT UNSIGNED,
    Date_inscription DATE NOT NULL,
    Victoire INT UNSIGNED NOT NULL,
    Nul INT UNSIGNED NOT NULL,
    Defaite INT UNSIGNED NOT NULL,
    But_marquer INT NOT NULL,
    But_encaisser INT NOT NULL,
    Point INT NOT NULL,
    PRIMARY KEY (id),
    CONSTRAINT fk_inscription_id_competition_competition_id 
      FOREIGN KEY (id_competition) REFERENCES competition(id),
    CONSTRAINT fk_inscription_id_equipe_equipe_id
      FOREIGN KEY (id_equipe) REFERENCES equipe(id),
    CONSTRAINT chk_inscription_but_encaisser CHECK (But_encaisser >= 0),
    CONSTRAINT chk_incription_but_marquer CHECK (But_marquer >= 0),
    CONSTRAINT chk_inscription_point CHECK (Point >= 0)
);

/* Samy Mehenni */
CREATE TABLE joueur (
    id INT UNSIGNED AUTO_INCREMENT,
    nom VARCHAR(255) NOT NULL,
    prenom VARCHAR(255) NOT NULL,
    num_licence VARCHAR(255) NOT NULL,
    poste VARCHAR(255) NOT NULL,
    est_suspendu BOOLEAN NOT NULL DEFAULT FALSE,
    PRIMARY KEY(id)
);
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

/* Samy Mehenni */
CREATE TABLE transfert (
    id INT AUTO_INCREMENT,
    date_transfert DATE NOT NULL,
    date_validation DATE NULL,
    statut VARCHAR(255) NOT NULL DEFAULT 'En attente',
    id_joueur INT NOT NULL,
    id_equipe_actuelle INT NULL,
    id_future_equipe INT NOT NULL,
    montant DECIMAL(10,2) NOT NULL,
    PRIMARY KEY (id),
    CONSTRAINT fk_transfert_id_joueur_joueur_id
        FOREIGN KEY (id_joueur) REFERENCES joueur(id),
    CONSTRAINT fk_transfert_id_equipe_actuelle_equipe_id
        FOREIGN KEY (id_equipe_actuelle) REFERENCES equipe(id),
    CONSTRAINT fk_transfert_id_future_equipe_equipe_id
        FOREIGN KEY (id_future_equipe) REFERENCES equipe(id),
    CONSTRAINT chk_transfert_statut
        CHECK (statut IN ("En attente", "Validé", "Refusé")),
    CONSTRAINT chk_transfert_date_validation_date_transfert
        CHECK (date_validation IS NULL OR date_validation >= date_transfert),
    CONSTRAINT chk_transfert_montant 
        CHECK (montant >= 0),
    INDEX idx_transfert_joueur_statut (id_joueur, statut)
);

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
  type_sanction VARCHAR(255) NOT NULL,
  date_debut_sanction DATE NOT NULL,
  date_fin_sanction DATE NOT NULL,
  motif VARCHAR(255) NOT NULL,
  id_joueur INT UNSIGNED NOT NULL,
  id_match INT UNSIGNED NOT NULL,
  PRIMARY KEY(id),
  CONSTRAINT fk_sanction_id_joueur_joueur_id
    FOREIGN KEY (id_joueur) REFERENCES joueur(id),
  CONSTRAINT fk_sanction_id_match_match_foot_id
    FOREIGN KEY (id_match) REFERENCES match_foot(id),

  CONSTRAINT chk_sanction_type CHECK (type_sanction IN ('Carton Jaune', 'Carton Rouge','Suspension')),
  CONSTRAINT chk_sanction_date_debut_sanction_date_fin_sanction CHECK (date_fin_sanction >= date_debut_sanction),
  INDEX idx_sanction_id_joueur_type_sanction (id_joueur, type_sanction)
);
