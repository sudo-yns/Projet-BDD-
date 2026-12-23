/*HAKOBYAN Ashot-David*/

DROP TRIGGER IF EXISTS t_bf_ins_stat_joueur_match;
DELIMITER $
CREATE TRIGGER t_bf_ins_stat_joueur_match
BEFORE INSERT 
ON stat_joueur_match FOR EACH ROW

BEGIN

DECLARE v_statut VARCHAR(255);
DECLARE v_id_equipe_domicile INT UNSIGNED;
DECLARE v_id_equipe_exterieure INT UNSIGNED;
DECLARE v_date_heure DATETIME;

SELECT statut,id_equipe_dom,id_equipe_ext,date_heure
INTO v_statut,v_id_equipe_domicile,v_id_equipe_exterieure,v_date_heure
FROM match_foot
WHERE id = NEW.id_match;

IF f_est_suspendu(NEW.id_joueur,DATE(v_date_heure)) IS TRUE THEN
    SIGNAL SQLSTATE '45000'
    SET MESSAGE_TEXT = 'Le joueur est suspendu pour ce match.';
END IF;



IF v_statut = 'Annule' THEN
    SIGNAL SQLSTATE '45000'
    SET MESSAGE_TEXT = 'Le match est annulé.';
END IF;

IF f_get_equipe_a_date(NEW.id_joueur,DATE(v_date_heure)) IS NULL OR f_get_equipe_a_date(NEW.id_joueur,DATE(v_date_heure)) NOT IN(v_id_equipe_domicile, v_id_equipe_exterieure) THEN
    SIGNAL SQLSTATE '45000'
    SET MESSAGE_TEXT = 'Le joueur ne fait pas partie des équipes du match.';
END IF;




END$
DELIMITER ;