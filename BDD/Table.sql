DROP TABLE IF EXISTS Inscription;
DROP TABLE IF EXISTS Competition;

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