/*Ashot-David HAKOBYAN*/

DROP FUNCTION IF EXISTS f_nb_cartons_jaune_comp;
DELIMITER $
CREATE FUNCTION f_nb_cartons_jaune_comp(
    in_id_joueur INT UNSIGNED,
    in_id_competition INT UNSIGNED
)
RETURNS INT UNSIGNED
NOT DETERMINISTIC
READS SQL DATA
BEGIN
DECLARE v_continuer BOOLEAN DEFAULT TRUE;
DECLARE v_verif_id_joueur INT UNSIGNED;
DECLARE v_verif_id_competition INT UNSIGNED;
DECLARE v_nb_cartons_jaune INT UNSIGNED;
DECLARE v_id_match_c INT UNSIGNED;
DECLARE v_total_cartons_jaune INT UNSIGNED DEFAULT 0;


DECLARE c_match CURSOR FOR
SELECT Match_foot.id
FROM Match_foot,Stat_joueur_match
WHERE Match_foot.id = Stat_joueur_match.id_match
AND Match_foot.id_competition = in_id_competition;

DECLARE CONTINUE HANDLER
FOR NOT FOUND
SET v_continuer = FALSE;


BEGIN
DECLARE EXIT HANDLER
FOR NOT FOUND
SIGNAL SQLSTATE '45000'
SET MESSAGE_TEXT="L'identifiant du joueur est invalide/inexistant";

SELECT id
INTO v_verif_id_joueur
FROM Joueur
WHERE id = in_id_joueur;

END;


BEGIN
DECLARE EXIT HANDLER
FOR NOT FOUND
SIGNAL SQLSTATE '45000'
SET MESSAGE_TEXT="L'identifiant de la compétition est invalide/inexistant";

SELECT id
INTO v_verif_id_competition
FROM Competition
WHERE id = in_id_competition;

END;



OPEN c_match;
b_match:LOOP
FETCH c_match
INTO v_id_match_c;

IF v_continuer=FALSE THEN
LEAVE b_match;
END IF;

SELECT COUNT(Sanction.id)
INTO v_nb_cartons_jaune
FROM Sanction
WHERE Sanction.id_joueur = in_id_joueur
AND Sanction.id_match = v_id_match_c
AND Sanction.type = 'Carton_Jaune';

SET v_total_cartons_jaune = v_total_cartons_jaune + v_nb_cartons_jaune; 

END LOOP b_match;
CLOSE c_match;
RETURN v_total_cartons_jaune;

END$
DELIMITER ;

/*HAKOBTYAN Ashot-David*/