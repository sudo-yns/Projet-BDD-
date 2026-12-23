DROP EVENT IF EXISTS e_reporter_matchs;
DROP TRIGGER IF EXISTS t_af_upd_match_foot;
DROP TRIGGER IF EXISTS t_bf_upd_match_foot;
DROP PROCEDURE IF EXISTS planifier_match;
DROP FUNCTION IF EXISTS est_creneau_libre;


DELIMITER $
/* Damessonou KOMBATE */
CREATE FUNCTION est_creneau_libre(
    in_type_ressource VARCHAR(30),
    in_id_res INT UNSIGNED,
    in_debut DATETIME,
    in_duree TIME
)
RETURNS BOOLEAN
READS SQL DATA
NOT DETERMINISTIC
BEGIN
    DECLARE v_fin DATETIME; -- fin du nouveau creneau
    DECLARE v_res_dispo BOOLEAN DEFAULT FALSE; -- disponibilité de la ressource
    DECLARE nb_conflits INT; -- nombre de matchs se chevauchant

    SET v_fin = ADDTIME(in_debut , in_duree); -- l'heure de fin

    -- DIsponibilité && conflits

    IF in_type_ressource = 'Stade' THEN

    SELECT disponible INTO v_res_dispo
    FROM stade
    WHERE id = in_id_res;

    SELECT count(*) 
    INTO nb_conflits
    FROM match_foot
    WHERE statut= 'Planifie' AND id_stade = in_id_res AND date_heure < v_fin AND in_debut < ADDTIME(date_heure, duree);


    ELSEIF in_type_ressource = 'Arbitre' THEN

    SELECT est_en_activite INTO v_res_dispo
    FROM arbitre
    WHERE id = in_id_res;

    SELECT count(*) 
    INTO nb_conflits
    FROM match_foot
    WHERE statut= 'Planifie' AND id_arbitre = in_id_res AND date_heure < v_fin AND in_debut < ADDTIME(date_heure, duree);

    ELSE
    RETURN FALSE;
    END IF;
    
    IF v_res_dispo IS NOT TRUE THEN
    RETURN FALSE;
    END IF;
    IF nb_conflits > 0 THEN
    RETURN FALSE;
    ELSE 
    RETURN TRUE;
    END IF;
END $
DELIMITER ;
/*Damessonou KOMBATE*/
DELIMITER //

CREATE PROCEDURE planifier_match(
    IN in_id_competition INT UNSIGNED,
    IN in_id_equipe_dom INT UNSIGNED,
    IN in_id_equipe_ext INT UNSIGNED,
    IN in_id_stade INT UNSIGNED,
    IN in_duree TIME,
    IN in_debut DATETIME,
    IN in_id_arbitre INT UNSIGNED
)
BEGIN
    DECLARE v_id_arbitre INT UNSIGNED DEFAULT NULL;
    DECLARE v_id_courant INT UNSIGNED ; -- id courant lu par le curseur
    DECLARE v_fini BOOLEAN DEFAULT FALSE;
    DECLARE v_nb_comp INT DEFAULT 0;
    
    -- Curseurs
    DECLARE c_arbitre CURSOR FOR SELECT id FROM arbitre WHERE est_en_activite = TRUE ORDER BY id;

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_fini = TRUE;
    -- verification



    IF in_duree <=0 OR in_duree IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT= 'Durée Invalide';
    END IF;
    IF in_id_equipe_dom = in_id_equipe_ext OR in_id_equipe_dom IS NULL OR in_id_equipe_ext IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT= 'Les deux equipes doivent etre différentes et non null';
    END IF;
    IF get_rang_equipe(in_id_equipe_dom, in_id_competition) IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT= 'Equipe domicile non inscrite';
    END IF;
    IF get_rang_equipe(in_id_equipe_ext, in_id_competition) IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT= 'Equipe exterieur non inscrite';
    END IF;


    SELECT count(*)
    INTO v_nb_comp
    FROM competition
    WHERE id = in_id_competition AND DATE(in_debut) BETWEEN date_deb AND date_fin;

    IF v_nb_comp = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT= 'Date hors competition ou competition inconnue';
    END IF;
    IF est_creneau_libre('Stade',in_id_stade,in_debut,in_duree) = FALSE THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT= 'Stade Occupe ou indisponible';
    END IF;
    IF in_id_arbitre IS NOT NULL THEN
        IF est_creneau_libre('Arbitre',in_id_arbitre,in_debut,in_duree) = FALSE THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT= 'Arbitre Occupe ou indisponible';
        ELSE
            SET v_id_arbitre = in_id_arbitre;
        END IF;
    ELSE
    SET v_fini = FALSE;
        OPEN c_arbitre;
        boucle_arbitre: LOOP

        FETCH c_arbitre INTO v_id_courant;

        IF v_fini = TRUE THEN
        LEAVE boucle_arbitre;
        END IF;
        IF est_creneau_libre('Arbitre',v_id_courant,in_debut,in_duree) = TRUE THEN
            SET v_id_arbitre = v_id_courant;
            LEAVE boucle_arbitre;
        END IF;
        END LOOP ;
        CLOSE c_arbitre;

        IF v_id_arbitre IS NULL THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT= 'Aucun arbitre libre pour ce créneau';
        END IF;
    END IF;

    INSERT INTO match_foot(date_heure,duree,statut,id_competition,id_equipe_dom,id_equipe_ext,id_stade,id_arbitre)
    VALUES (in_debut,in_duree,'Planifie',in_id_competition,in_id_equipe_dom,in_id_equipe_ext,in_id_stade,v_id_arbitre);
END //
DELIMITER ;
/* Damessnou KOMBATE*/
DELIMITER //

CREATE TRIGGER t_bf_upd_match_foot 
BEFORE UPDATE ON match_foot
FOR EACH ROW
BEGIN

    DECLARE v_type VARCHAR(50);
    IF NEW.statut = 'Termine' AND (NEW.score_dom IS NULL OR NEW.score_ext IS NULL) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT= 'Match termine sans score';
    END IF;
    SELECT type INTO v_type FROM competition WHERE id = NEW.id_competition;

    IF NEW.statut = 'Termine' AND v_type = 'Tournoi' AND NEW.score_dom = NEW.score_ext THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT= 'Match nul en interdit en Tournoi';
    END IF;

END //
DELIMITER ;
/* Damessnou KOMBATE*/
DELIMITER //

CREATE TRIGGER t_af_upd_match_foot 
AFTER UPDATE ON match_foot
FOR EACH ROW
BEGIN

IF (OLD.statut = 'Termine' OR NEW.statut = 'Termine') AND (OLD.statut <> NEW.statut OR NOT(OLD.score_dom <=> NEW.score_dom )OR NOT(OLD.score_ext <=> NEW.score_ext)) THEN
    CALL recalculer_classement(NEW.id_competition);
    END IF;
END //
DELIMITER ;
/* Damessnou KOMBATE*/
CREATE EVENT e_reporter_matchs
ON SCHEDULE EVERY 1 DAY
ON COMPLETION PRESERVE 
ENABLE 
DO
UPDATE match_foot SET statut = 'Reporte' WHERE statut= 'Planifie' AND date_heure < NOW() - INTERVAL 48 HOUR;