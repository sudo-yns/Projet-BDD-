DROP FUNCTION IF EXISTS get_rang_equipe;
DROP PROCEDURE IF EXISTS recalculer_classement;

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
    DECLARE v_existe INT DEFAULT 0;
    DECLARE v_equipe_dom INT;
    DECLARE v_equipe_ext INT;
    DECLARE v_score_dom INT;
    DECLARE v_score_ext INT;

    DECLARE c_match_terminee CURSOR FOR
        SELECT id_equipe_dom, id_equipe_ext, score_dom, score_ext
        FROM Match_foot
        WHERE id_competition = in_id_comp
          AND statut = 'Termine';

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_continuer = TRUE;


    SELECT COUNT(*) INTO v_existe
    FROM Competition
    WHERE id = in_id_comp;

    IF v_existe = 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Competition inexistante';
    END IF;


    UPDATE Inscription
    SET Victoire = 0, Nul = 0, Defaite = 0,
        But_marquer = 0, But_encaisser = 0, Point = 0
    WHERE id_competition = in_id_comp;

    OPEN c_match_terminee;

    l: LOOP
        FETCH c_match_terminee
            INTO v_equipe_dom, v_equipe_ext, v_score_dom, v_score_ext;

        IF v_continuer THEN
            LEAVE l;
        END IF;

        IF v_score_dom > v_score_ext THEN

            UPDATE Inscription
            SET Victoire = Victoire + 1, Point = Point + 3,
                But_marquer = But_marquer + v_score_dom,
                But_encaisser = But_encaisser + v_score_ext
            WHERE id_competition = in_id_comp AND id_equipe = v_equipe_dom;

            UPDATE Inscription
            SET Defaite = Defaite + 1,
                But_marquer = But_marquer + v_score_ext,
                But_encaisser = But_encaisser + v_score_dom
            WHERE id_competition = in_id_comp AND id_equipe = v_equipe_ext;
        END IF;

        IF v_score_dom < v_score_ext THEN

            UPDATE Inscription
            SET Victoire = Victoire + 1, Point = Point + 3,
                But_marquer = But_marquer + v_score_ext,
                But_encaisser = But_encaisser + v_score_dom
            WHERE id_competition = in_id_comp AND id_equipe = v_equipe_ext;

            UPDATE Inscription
            SET Defaite = Defaite + 1,
                But_marquer = But_marquer + v_score_dom,
                But_encaisser = But_encaisser + v_score_ext
            WHERE id_competition = in_id_comp AND id_equipe = v_equipe_dom;
        END IF;

        IF v_score_dom = v_score_ext THEN

            UPDATE Inscription
            SET Nul = Nul + 1, Point = Point + 1,
                But_marquer = But_marquer + v_score_dom,
                But_encaisser = But_encaisser + v_score_ext
            WHERE id_competition = in_id_comp AND id_equipe = v_equipe_dom;

            UPDATE Inscription
            SET Nul = Nul + 1, Point = Point + 1,
                But_marquer = But_marquer + v_score_ext,
                But_encaisser = But_encaisser + v_score_dom
            WHERE id_competition = in_id_comp AND id_equipe = v_equipe_ext;
        END IF;
        
    END LOOP;

    CLOSE c_match_terminee;
END;