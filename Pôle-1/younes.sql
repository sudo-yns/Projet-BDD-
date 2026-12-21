DROP TABLE IF EXISTS Inscription;
DROP TABLE IF EXISTS Competition;
DROP FUNCTION IF EXISTS get_rang_equipe;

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

CREATE FUNCTION get_rang_equipe(
    in_id_eq INT UNSIGNED,
    in_id_comp INT UNSIGNED
)
RETURNS INT
NOT DETERMINISTIC
READS SQL DATA
BEGIN
    DECLARE v_point INT UNSIGNED;
    DECLARE v_but_diff INT;
    DECLARE v_but INT;
    DECLARE v_but_enc INT;
    DECLARE v_rang INT;

    SELECT Point, But_marquer, But_encaisser INTO v_point, v_but, v_but_enc
    FROM Inscription
    WHERE id_equipe = in_id_eq
    AND id_competition = in_id_comp;

    IF v_point IS NULL THEN
        RETURN NULL;
    END IF;

    SET v_but_diff = v_but - v_but_enc;

    SELECT COUNT(*) INTO v_rang
    FROM Inscription
    WHERE id_competition = in_id_comp
    AND (Point > v_point
    OR (Point = v_point AND (But_marquer - But_encaisser) > v_but_diff)
    OR (Point = v_point AND (But_marquer - But_encaisser) = v_but_diff AND But_marquer > v_but)
    );

    RETURN 1 + v_rang;
END;

CREATE PROCEDURE recalculer_classement (
    IN in_id_comp INT
)
BEGIN
    DECLARE v_continuer BOOLEAN DEFAULT FALSE;
    DECLARE v_match_terminee VARCHAR(30);
    DECLARE v_comp INT UNSIGNED;