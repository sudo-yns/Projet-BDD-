DROP FUNCTION IF EXISTS get_rang_equipe;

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