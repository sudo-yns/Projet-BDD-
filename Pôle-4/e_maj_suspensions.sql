/*HAKOBYAN Ashot-David*/

DROP EVENT IF EXISTS e_maj_suspensions;
DELIMITER $
CREATE EVENT e_maj_suspensions
ON SCHEDULE EVERY 1 DAY
STARTS CURRENT_DATE + INTERVAL 1 DAY
DO
BEGIN
    DECLARE v_continuer BOOLEAN DEFAULT TRUE;
    DECLARE v_id_joueur INT UNSIGNED;
    DECLARE v_id_competition INT UNSIGNED;
    DECLARE v_nb_sanctions INT UNSIGNED;
    DECLARE v_id_match INT UNSIGNED;

    DECLARE c_suspensions CURSOR FOR
    SELECT DISTINCT id_joueur,id_competition
    FROM sanction,match_foot
    WHERE sanction.id_match = match_foot.id
    AND sanction.type = 'Carton_Jaune'; /*On cherche les joueurs de la compétition ayant au moins 1 carton jaune*/

    DECLARE CONTINUE HANDLER
    FOR NOT FOUND
    SET v_continuer = FALSE;




    OPEN c_suspensions;
    b_suspensions:LOOP
    FETCH c_suspensions
    INTO v_id_joueur,v_id_competition;

    IF v_continuer = FALSE THEN
        LEAVE b_suspensions;
    END IF;

    SELECT COUNT(sanction.id)
    INTO v_nb_sanctions
    FROM sanction,match_foot
    WHERE sanction.id_match = match_foot.id
    AND match_foot.id_competition = v_id_competition
    AND sanction.id_joueur = v_id_joueur
    AND sanction.type = 'Suspension'; /*On regarde s'ils ont déjà eu une suspension*/

   
    IF f_nb_cartons_jaune_comp(v_id_joueur,v_id_competition) >= 3 AND v_nb_sanctions=0 THEN /*Si ils n'ont jamais eu de suspension et qu'ils ont un nb_cartons jaune >=3 alors ils doivent être suspendu*/
        SELECT id_match
        INTO v_id_match
        FROM sanction,match_foot
        WHERE sanction.id_match=match_foot.id
        AND match_foot.id_competition=v_id_competition
        AND sanction.id_joueur=v_id_joueur
        AND sanction.type='Carton_Jaune'
        ORDER BY match_foot.date_heure DESC LIMIT 1; /*On récupère l'id du dernier match ou le dernier carton jaune a été prononcé avant la suspension*/

        INSERT INTO sanction(type,date_debut,date_fin,motif,id_joueur,id_match)
        VALUES('Suspension',CURRENT_DATE,CURRENT_DATE + INTERVAL 1 MONTH,'Suspension pour accumulation de 3 cartons jaunes',v_id_joueur,v_id_match); /*On ajoute le joueur à la liste des sanctions déjà existantes*/
    END IF;


    END LOOP b_suspensions;
    CLOSE c_suspensions;


    UPDATE joueur
    SET est_suspendu=joueur.id IN(
        SELECT id_joueur
        FROM sanction
        WHERE type IN('Carton_Rouge','Suspension') AND CURRENT_DATE BETWEEN date_debut AND date_fin 
    ); /*On modifie l'attribut est_suspendu du joueur s'il a reçu un carton_rouge directement ou 3 cartons_jaune d'affilé dans la même compétition et si il est encore suspendu*/
    


END$
DELIMITER ;