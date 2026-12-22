DROP FUNCTION IF EXISTS get_rang_equipe;
DROP PROCEDURE IF EXISTS recalculer_classement;
DROP TRIGGER IF EXISTS t_bf_ins_inscription;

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
    FROM inscription
    WHERE id_equipe = in_id_eq
    AND id_competition = in_id_comp;

    IF v_point IS NULL THEN
        RETURN NULL;
    END IF;

    SET v_but_diff = v_but - v_but_enc;

    SELECT COUNT(*) INTO v_rang
    FROM inscription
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
        FROM match_foot
        WHERE id_competition = in_id_comp
          AND statut = 'Termine';

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_continuer = TRUE;


    SELECT COUNT(*) INTO v_existe
    FROM competition
    WHERE id = in_id_comp;

    IF v_existe = 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Competition inexistante';
    END IF;


    UPDATE inscription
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

            UPDATE inscription
            SET Victoire = Victoire + 1, Point = Point + 3,
                But_marquer = But_marquer + v_score_dom,
                But_encaisser = But_encaisser + v_score_ext
            WHERE id_competition = in_id_comp AND id_equipe = v_equipe_dom;

            UPDATE inscription
            SET Defaite = Defaite + 1,
                But_marquer = But_marquer + v_score_ext,
                But_encaisser = But_encaisser + v_score_dom
            WHERE id_competition = in_id_comp AND id_equipe = v_equipe_ext;
        END IF;

        IF v_score_dom < v_score_ext THEN

            UPDATE inscription
            SET Victoire = Victoire + 1, Point = Point + 3,
                But_marquer = But_marquer + v_score_ext,
                But_encaisser = But_encaisser + v_score_dom
            WHERE id_competition = in_id_comp AND id_equipe = v_equipe_ext;

            UPDATE inscription
            SET Defaite = Defaite + 1,
                But_marquer = But_marquer + v_score_dom,
                But_encaisser = But_encaisser + v_score_ext
            WHERE id_competition = in_id_comp AND id_equipe = v_equipe_dom;
        END IF;

        IF v_score_dom = v_score_ext THEN

            UPDATE inscription
            SET Nul = Nul + 1, Point = Point + 1,
                But_marquer = But_marquer + v_score_dom,
                But_encaisser = But_encaisser + v_score_ext
            WHERE id_competition = in_id_comp AND id_equipe = v_equipe_dom;

            UPDATE inscription
            SET Nul = Nul + 1, Point = Point + 1,
                But_marquer = But_marquer + v_score_ext,
                But_encaisser = But_encaisser + v_score_dom
            WHERE id_competition = in_id_comp AND id_equipe = v_equipe_ext;
        END IF;
        
    END LOOP;

    CLOSE c_match_terminee;
END;

CREATE TRIGGER t_bf_ins_inscription
BEFORE INSERT ON inscription
FOR EACH ROW
BEGIN
    DECLARE v_date_deb DATE;
    DECLARE v_date_inscription DATE;

    SELECT date_deb INTO v_date_deb
    FROM competition
    WHERE id = NEW.id_competition;

    SELECT date_inscription INTO v_date_inscription
    FROM inscription
    WHERE id_competition = NEW.id_competition;

    IF v_date_inscription > v_date_deb THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Competition deja lancee.';
    END IF;

    SET NEW.Victoire = 0, NEW.Defaite = 0, 
    NEW.Nul = 0, NEW.But_encaisser = 0, NEW.But_marquer = 0, NEW.Point = 0;

END;

CREATE EVENT evt_resync_classments
ON SCHEDULE
    EVERY 1 WEEK
    STARTS '2026-12-27 23:00:00'
DO 
BEGIN
    DECLARE v_continuer BOOLEAN DEFAULT FALSE;
    DECLARE v_comp INT;

    DECLARE c_comp_en_cour CURSOR FOR
    SELECT id
    FROM competition
    WHERE CURDATE() BETWEEN date_deb AND date_fin;

    DECLARE CONTINUE HANDLER
    FOR NOT FOUND
    SET v_continuer = TRUE;

    OPEN c_comp_en_cour;
    
    l: LOOP
        FETCH c_comp_en_cour INTO v_comp;
        IF v_continuer = TRUE THEN
            LEAVE l;
        END IF;

        CALL recalculer_classement(v_comp);
        SET v_continuer = FALSE;
    END LOOP;

    CLOSE c_comp_en_cour;
END;