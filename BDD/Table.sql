DROP TABLE IF EXISTS Inscription;
DROP TABLE IF EXISTS Competition;
DROP TABLE IF EXISTS Joueur;
DROP TABLE IF EXISTS Match_foot;
DROP TABLE IF EXISTS Transfert;
DROP TABLE IF EXISTS Stat_joueur_match;
DROP TABLE IF EXISTS Sanction;


CREATE TABLE Competition (
    id INT UNSIGNED AUTO_INCREMENT,
    Nom VARCHAR(100) NOT NULL,
    Saison VARCHAR(100) NOT NULL,
    Type VARCHAR(50) NOT NULL,
    Date_debut DATE NOT NULL,
    Date_fin DATE NOT NULL,
    PRIMARY KEY(id)
);

CREATE TABLE Inscription (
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
      FOREIGN KEY (id_competition) REFERENCES Competition(id),
    CONSTRAINT fk_inscription_id_equipe_equipe_id
      FOREIGN KEY (id_equipe) REFERENCES Equipe(id)
    CONSTRAINT chk_inscription_but_encaisser CHECK (But_encaisser >= 0),
    CONSTRAINT chk_incription_but_marquer CHECK (But_marquer >= 0),
    CONSTRAINT chk_inscription_point CHECK (Point >= 0)
);


CREATE TABLE Joueur (
    id INT UNSIGNED AUTO_INCREMENT,
    nom VARCHAR(255) NOT NULL,
    prenom VARCHAR(255) NOT NULL,
    num_licence VARCHAR(255) NOT NULL,
    poste VARCHAR(255) NOT NULL,
    est_suspendu BOOLEAN NOT NULL DEFAULT FALSE
    PRIMARY KEY(id)
);

CREATE TABLE Match_foot(
  id INT UNSIGNED AUTO_INCREMENT,
  date_heure DATETIME NOT NULL,
  duree TIME NOT NULL,
  score_dom INT UNSIGNED,
  score_ext INT UNSIGNED,
  statut ENUM('Planifie','Terminé','Annulé') NOT NULL,
  CONSTRAINT fk_id_competition 
  FOREIGN KEY (id_competition) REFERENCES Competition(id),

  CONSTAINT fk_id_equipe_dom
  FOREIGN KEY (id_equipe_dom) REFERENCES Equipe(id),

  CONSTRAINT fk_id_equipe_ext
  FOREIGN KEY (id_equipe_ext) REFERENCES Equipe(id),

  CONSTRAINT fk_id_stade
  FOREIGN KEY (id_stade) REFERENCES Stade(id),

  CONSTRAINT fk_id_arbitre
  FOREIGN KEY (id_arbitre) REFERENCES Arbitre(id),

  CONSTRAINT chk_equipe_id_equipe_dom_equipe_id_equipe_ext CHECK(id_equipe_dom <> id_equipe_ext),

  CONSTRAINT chk_match_foot_score_dom_score_ext CHECK(score_dom >= 0 AND score_ext >= 0),

  CONSTRAINT chk_match_foot_statut CHECK(statut IN ('Planifie','Terminé','Annulé')),

  CONSTRAINT idx_match_foot_id_stade_date_heure INDEX(id_stade,date_heure),

  CONSTRAINT idx_match_foot_id_arbitre_date_heure INDEX(id_arbitre,date_heure)
);

  CREATE TABLE Transfert (
      id INT UNSIGNED AUTO_INCREMENT,
      date_transfert DATE NOT NULL,
      montant DECIMAL(10,2) NOT NULL,
      statut VARCHAR(255) NOT NULL,
      id_joueur INT UNSIGNED NOT NULL,
      id_equipe_actuelle INT UNSIGNED NOT NULL,
      id_future_equipe INT UNSIGNED NOT NULL,
      PRIMARY KEY(id),
      CONSTRAINT fk_transfert_id_joueur_joueur_id
        FOREIGN KEY (id_joueur) REFERENCES Joueur(id),

      CONSTRAINT fk_transfert_id_equipe_actuelle_equipe_id
        FOREIGN KEY (id_equipe_actuelle) REFERENCES Equipe(id),

      CONSTRAINT fk_transfert_id_equipe_future_equipe_id
        FOREIGN KEY (id_future_equipe) REFERENCES Equipe(id),

      CONSTRAINT chk_transfert_montant CHECK (montant >= 0),
      CONSTRAINT chk_transfert_statut CHECK (statut IN ('En_attente','Validé','Refusé'))
);

CREATE TABLE Stat_joueur_match(
  id INT UNSIGNED AUTO_INCREMENT,
  id_match INT UNSIGNED NOT NULL,
  id_joueur INT UNSIGNED NOT NULL,
  nb_buts INT UNSIGNED NOT NULL DEFAULT 0,
  nb_passes_decisives INT UNSIGNED NOT NULL DEFAULT 0,
  est_titulaire BOOLEAN NOT NULL DEFAULT FALSE,
  PRIMARY KEY(id),
  CONSTRAINT fk_stat_joueur_match_id_match_match_foot_id
    FOREIGN KEY (id_match) REFERENCES Match_foot(id),
  CONSTRAINT fk_stat_joueur_match_id_joueur_joueur_id
    FOREIGN KEY (id_joueur) REFERENCES Joueur(id),
  CONSTRAINT chk_stat_joueur_match_nb_buts CHECK (nb_buts >= 0),
  CONSTRAINT chk_stat_joueur_match_nb_passes_decisives CHECK (nb_passes_decisives >= 0),
  CONSTRAINT unq_stat_joueur_match_id_match_id_joueur UNIQUE (id_match, id_joueur)
);

CREATE TABLE Sanction (
  id INT UNSIGNED AUTO_INCREMENT,
  type_sanction VARCHAR(255) NOT NULL,
  date_debut_sanction DATE NOT NULL,
  date_fin_sanction DATE NOT NULL,
  motif VARCHAR(255) NOT NULL,
  id_joueur INT UNSIGNED NOT NULL,
  id_match INT UNSIGNED NOT NULL,
  PRIMARY KEY(id),
  CONSTRAINT fk_sanction_id_joueur_joueur_id
    FOREIGN KEY (id_joueur) REFERENCES Joueur(id),
  CONSTRAINT fk_sanction_id_match_match_foot_id
    FOREIGN KEY (id_match) REFERENCES Match_foot(id),

  CONSTRAINT chk_sanction_type CHECK (type_sanction IN ('Carton Jaune', 'Carton Rouge','Suspension')),
  CONSTRAINT chk_sanction_date_debut_sanction_date_fin_sanction CHECK (date_fin_sanction >= date_debut_sanction),
  CONSTRAINT idx_sanction_id_joueur_type_sanction INDEX(id_joueur, type_sanction)
);
