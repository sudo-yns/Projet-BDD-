/*Ashot-David HAKOBYAN*/

DROP PROCEDURE IF EXISTS p_verifier_coherence_feuille_match;
DELIMITER $
CREATE PROCEDURE p_verifier_coherence_feuille_match(
    IN in_id_match INT UNSIGNED
)
BEGIN
DECLARE v_continuer BOOLEAN DEFAULT TRUE;/*Variable pour fin de boucle/handler */
DECLARE v_verif_id_match INT UNSIGNED;

DECLARE v_score_dom INT UNSIGNED;/*Variable pour stocker les différentes informations du match*/
DECLARE v_score_ext INT UNSIGNED;
DECLARE v_date_heure DATETIME;
DECLARE v_id_joueur INT UNSIGNED;
DECLARE v_nb_buts_joueur INT UNSIGNED;


DECLARE v_id_equipe_joueur INT UNSIGNED;/*Variable pour stocker l'identifiant de l'équipe du joueur à la date du match*/
DECLARE v_id_equipe_dom INT UNSIGNED;/*Variable pour stocker l'identifiant de l'équipe domicile du match*/
DECLARE v_id_equipe_ext INT UNSIGNED;/*Variable pour stocker l'identifiant de l'équipe extérieur du match*/

DECLARE v_score_dom_total INT UNSIGNED DEFAULT 0;
DECLARE v_score_ext_total INT UNSIGNED DEFAULT 0;


DECLARE c_infos_joueur_match CURSOR FOR
SELECT id_joueur,nb_buts
FROM stat_joueur_match
WHERE id_match = in_id_match;

DECLARE CONTINUE HANDLER
FOR NOT FOUND
SET v_continuer = FALSE;


BEGIN
DECLARE EXIT HANDLER
FOR NOT FOUND
SIGNAL SQLSTATE '45000'
SET MESSAGE_TEXT="L'identifiant du match est invalide/inexistant";

SELECT id,score_dom,score_ext,date_heure,id_equipe_dom,id_equipe_ext /*Vérification de l'existence du match et récupération des informations nécessaires à la feuille de match*/
INTO v_verif_id_match,v_score_dom,v_score_ext,v_date_heure,v_id_equipe_dom,v_id_equipe_ext
FROM match_foot
WHERE id = in_id_match;

END;

OPEN c_infos_joueur_match;
b_infos_joueur_match:LOOP
FETCH c_infos_joueur_match
INTO v_id_joueur,v_nb_buts_joueur;

IF v_continuer = FALSE THEN
LEAVE b_infos_joueur_match;
END IF;

SELECT f_get_equipe_a_date(v_id_joueur,DATE(v_date_heure))
INTO v_id_equipe_joueur;

IF v_id_equipe_joueur = v_id_equipe_dom THEN
SET v_score_dom_total = v_score_dom_total + v_nb_buts_joueur;
ELSEIF v_id_equipe_joueur = v_id_equipe_ext THEN
SET v_score_ext_total = v_score_ext_total + v_nb_buts_joueur;
END IF;

END LOOP b_infos_joueur_match;
CLOSE c_infos_joueur_match;

SELECT v_score_dom,v_score_dom_total AS total_but_domicile,v_score_ext,v_score_ext_total AS total_but_exterieur;


IF v_score_dom_total <> v_score_dom THEN
SIGNAL SQLSTATE '45000'
SET MESSAGE_TEXT="Le score de l'équipe domicile ne correspond pas au total des buts des joueurs";
END IF;

IF v_score_ext_total > v_score_ext THEN
SIGNAL SQLSTATE '45000'
SET MESSAGE_TEXT="Le score de l'équipe extérieur ne correspond pas au total des buts des joueurs";
END IF;




END$
DELIMITER ;