/* Samy Mehenni */
DROP FUNCTION IF EXISTS f_get_equipe_a_date;
DELIMITER $
CREATE FUNCTION f_get_equipe_a_date(
    in_id_joueur INT,
    in_date DATE
)
RETURNS INT
NOT DETERMINISTIC
READS SQL DATA
BEGIN
    DECLARE v_verif INT DEFAULT NULL;
    DECLARE v_id_equipe INT DEFAULT NULL;

    /* on verifie que le joueur existe */
    BEGIN
        DECLARE EXIT HANDLER
        FOR NOT FOUND
        SIGNAL SQLSTATE "45000"
        SET MESSAGE_TEXT = "joueur inexistant";

        SELECT id
        INTO v_verif
        FROM joueur
        WHERE id = in_id_joueur;
    END;

    /* on cherche le dernier transfert validé (NULL si le joueur est libre) */
    BEGIN
        DECLARE CONTINUE HANDLER
        FOR NOT FOUND
        BEGIN
        END;

        SELECT id_future_equipe
        INTO v_id_equipe
        FROM transfert
        WHERE id_joueur = in_id_joueur
          AND statut = "Validé"
          AND date_validation <= in_date
        ORDER BY date_validation DESC, id DESC
        LIMIT 1;
    END;

    RETURN v_id_equipe;
END;
$
DELIMITER ;

/* Samy Mehenni */
DROP FUNCTION IF EXISTS f_est_suspendu;
DELIMITER $
CREATE FUNCTION f_est_suspendu(
    in_id_joueur INT,
    in_date DATE
)
RETURNS BOOLEAN
NOT DETERMINISTIC
READS SQL DATA
BEGIN
    DECLARE v_verif INT DEFAULT NULL;
    DECLARE v_suspension INT DEFAULT NULL;

    /* on verifie que le joueur existe */
    BEGIN
        DECLARE EXIT HANDLER
        FOR NOT FOUND
        SIGNAL SQLSTATE "45000"
        SET MESSAGE_TEXT = "joueur introuvable";

        SELECT id
        INTO v_verif
        FROM joueur
        WHERE id = in_id_joueur;
    END;

    /* on verifie si le joueur à une suspension à la date donnée */
    BEGIN
        DECLARE CONTINUE HANDLER
        FOR NOT FOUND
        BEGIN
        END;

        SELECT id
        INTO v_suspension
        FROM sanction
        WHERE id_joueur = in_id_joueur AND type = 'Suspension'
            AND date_debut <= in_date AND (date_fin IS NULL OR in_date <= date_fin)
        LIMIT 1;
    END;

    IF v_suspension IS NULL THEN
        RETURN FALSE;
    ELSE
        RETURN TRUE;
    END IF;
END;
$
DELIMITER ;

/* Samy Mehenni */
DROP PROCEDURE IF EXISTS p_valider_transfert;
DELIMITER $
CREATE PROCEDURE p_valider_transfert(
    IN in_id_transfert INT
)
BEGIN
    DECLARE v_id_joueur INT DEFAULT NULL;
    DECLARE v_id_equipe_actuelle INT DEFAULT NULL;
    DECLARE v_statut VARCHAR(255) DEFAULT NULL;
    DECLARE v_date_transfert DATE DEFAULT NULL;
    DECLARE v_est_suspendu BOOLEAN DEFAULT FALSE;
    DECLARE v_club_actuel INT DEFAULT NULL;

    /* on verifie que le transfert existe */
    BEGIN
        DECLARE EXIT HANDLER
        FOR NOT FOUND
        SIGNAL SQLSTATE "45000"
        SET MESSAGE_TEXT = "transfert introuvable";

        SELECT id_joueur, id_equipe_actuelle, statut, date_transfert
        INTO v_id_joueur, v_id_equipe_actuelle, v_statut, v_date_transfert
        FROM transfert
        WHERE id = in_id_transfert;
    END;

    /* on verfie le statut et la date */
    IF v_statut != "En attente" THEN
        SIGNAL SQLSTATE "45000"
        SET MESSAGE_TEXT = "le transfert n'est pas en attente";
    END IF;

    IF CURRENT_DATE() < v_date_transfert THEN
        SIGNAL SQLSTATE "45000"
        SET MESSAGE_TEXT = "date de validation anterieure a la date de demande";
    END IF;

    /* on verifie si le joueur est suspendu */
    SET v_est_suspendu = f_est_suspendu(v_id_joueur, CURRENT_DATE());

    IF v_est_suspendu = TRUE THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'le joueur est suspendu';
    END IF;


    /* On vérifie que l'équipe actuelle correspond toujours
   au club actuel du joueur */
    SET v_club_actuel = f_get_equipe_a_date(v_id_joueur, CURRENT_DATE());

    /* <=> correspond à = mais accepte les null (stackoverflow) */
    IF NOT (v_id_equipe_actuelle <=> v_club_actuel) THEN
        SIGNAL SQLSTATE "45000"
        SET MESSAGE_TEXT =
            "L'équipe actuelle ne correspond plus au club actuel du joueur";
    END IF;


    /* on valide le transfert */
    UPDATE transfert
    SET statut = "Validé",
        date_validation = CURRENT_DATE()
    WHERE id = in_id_transfert;

    /* on refuse les autres demandes en attente du même joueur */
    UPDATE transfert
    SET statut = "Refusé"
    WHERE id_joueur = v_id_joueur AND statut = "En attente" AND id != in_id_transfert;
END;
$
DELIMITER ;

/* Samy Mehenni */
DROP PROCEDURE IF EXISTS p_bilan_effectifs_equipes;
DELIMITER $
CREATE PROCEDURE p_bilan_effectifs_equipes(
    IN in_date_bilan DATE
)
BEGIN
    DECLARE v_nb_equipes INT DEFAULT 0;
    DECLARE v_nb_joueurs_affectes INT DEFAULT 0;
    DECLARE v_nb_joueurs_libres INT DEFAULT 0;
    DECLARE v_id_equipe INT DEFAULT NULL;
    DECLARE v_nom_equipe VARCHAR(255) DEFAULT NULL;
    DECLARE v_ville_equipe VARCHAR(255) DEFAULT NULL;
    DECLARE v_nb_joueurs INT DEFAULT 0;
    DECLARE v_nb_suspendus INT DEFAULT 0;
    DECLARE v_id_joueur INT DEFAULT NULL;
    DECLARE v_nom_joueur VARCHAR(255) DEFAULT NULL;
    DECLARE v_prenom_joueur VARCHAR(255) DEFAULT NULL;
    DECLARE v_poste_joueur VARCHAR(255) DEFAULT NULL;
    DECLARE v_statut_libre VARCHAR(255) DEFAULT NULL;
    DECLARE v_continuer BOOLEAN DEFAULT TRUE;

    BEGIN
        /* on verifie qu'il y a au moins une équipe enregistrer  */
        SELECT COUNT(id)
        INTO v_nb_equipes
        FROM equipe;

        IF v_nb_equipes = 0 THEN
            SIGNAL SQLSTATE "45000"
            SET MESSAGE_TEXT = "Bilan impossible car aucune equipe n'est enregistree dans la base";
        END IF;
    END;
    /* bilan équipe par équipe */
    BEGIN
        DECLARE c_equipes CURSOR FOR
        SELECT id, nom, ville
        FROM equipe;

        DECLARE CONTINUE HANDLER
        FOR NOT FOUND
        SET v_continuer = FALSE;

        OPEN c_equipes;

        b_equipes: LOOP
            FETCH c_equipes
            INTO v_id_equipe, v_nom_equipe, v_ville_equipe;

            IF v_continuer = FALSE THEN
                LEAVE b_equipes;
            END IF;

            /* on compte l'effectif total du club à la date demandée */
            SELECT COUNT(id)
            INTO v_nb_joueurs
            FROM joueur
            WHERE f_get_equipe_a_date(id, in_date_bilan) = v_id_equipe;

            /* on compte le nb de joueurs suspendus dans cet effectif à la date demandée */
            SELECT COUNT(id)
            INTO v_nb_suspendus
            FROM joueur
            WHERE f_get_equipe_a_date(id, in_date_bilan) = v_id_equipe AND f_est_suspendu(id, in_date_bilan) = TRUE;

            SET v_nb_joueurs_affectes = v_nb_joueurs_affectes + v_nb_joueurs;

            /* affichage des résultat de l'équipe */
            SELECT CONCAT(v_nom_equipe, " (", v_ville_equipe, ")\n", 
                            CAST(v_nb_joueurs AS CHAR), " joueurs\n",
                            CAST(v_nb_suspendus AS CHAR), " suspendu") AS bilan_equipe;

            /* affichage de la liste des joueurs du club à cette date */
            SELECT id, nom, prenom, poste, f_est_suspendu(id, in_date_bilan) AS est_suspendu
            FROM joueur
            WHERE f_get_equipe_a_date(id, in_date_bilan) = v_id_equipe
            ORDER BY nom ASC, prenom ASC;
        END LOOP b_equipes;

        CLOSE c_equipes;
    END;

    /* on recense les joueurs libres à la date demandée */
    BEGIN
        DECLARE c_joueurs_libres CURSOR FOR
        SELECT id, nom, prenom, poste
        FROM joueur
        WHERE f_get_equipe_a_date(id, in_date_bilan) IS NULL
        ORDER BY nom ASC, prenom ASC;

        DECLARE CONTINUE HANDLER
        FOR NOT FOUND
        SET v_continuer = FALSE;

        SET v_continuer = TRUE;

        OPEN c_joueurs_libres;

        b_joueurs_libres: LOOP
            FETCH c_joueurs_libres
            INTO v_id_joueur, v_nom_joueur, v_prenom_joueur, v_poste_joueur;

            IF v_continuer = FALSE THEN
                LEAVE b_joueurs_libres;
            END IF;

            SET v_nb_joueurs_libres = v_nb_joueurs_libres + 1;

            IF f_est_suspendu(v_id_joueur, in_date_bilan) = TRUE THEN
                SET v_statut_libre = "Libre, mais suspendu";
            ELSE 
                SET v_statut_libre = "Libre";
            END IF;

            SELECT CONCAT(v_prenom_joueur, " ", v_nom_joueur, " (", v_poste_joueur, ") : ", v_statut_libre) AS joueur_libre;
        END LOOP b_joueurs_libres;

        CLOSE c_joueurs_libres;
    END;

    /* Synthèse globale de la ligue */
    SELECT CONCAT("Bilan au ", CAST(in_date_bilan AS CHAR), " : ", CAST(v_nb_equipes AS CHAR), " equipes, ",
        CAST(v_nb_joueurs_affectes AS CHAR), " joueurs en club, ", CAST(v_nb_joueurs_libres AS CHAR), " joueurs libre") AS synthese_ligue;
END;
$
DELIMITER ;

/* Samy Mehenni */
DROP TRIGGER IF EXISTS t_bf_ins_transfert;
DELIMITER $
CREATE TRIGGER t_bf_ins_transfert
BEFORE INSERT
ON transfert FOR EACH ROW
BEGIN
    DECLARE v_club_actuel INT DEFAULT NULL;
    DECLARE v_nb_doublon INT DEFAULT 0;

    IF NEW.date_transfert IS NULL THEN
        SIGNAL SQLSTATE "45000"
        SET MESSAGE_TEXT = "La date de transfert est obligatoire";
    END IF;

    /* on bloque les transferts vers le même club */
    IF NEW.id_equipe_actuelle = NEW.id_future_equipe THEN
        SIGNAL SQLSTATE "45000"
        SET MESSAGE_TEXT = "Le club actuel et le futur club ne doivent pas être identiques";
    END IF;

    /*  on verifie si le club actuel inseré est corrrect à la date de transfert */
    SET v_club_actuel = f_get_equipe_a_date(NEW.id_joueur, NEW.date_transfert);

    IF NOT (NEW.id_equipe_actuelle <=> v_club_actuel) THEN
        SIGNAL SQLSTATE "45000"
        SET MESSAGE_TEXT = "L'id de l'equipe actuelle ne correspond pas au club du joueur a cette date";
    END IF;

    /* on regarde si cette offre a déjà été faite ou nn */
    SELECT COUNT(id)
    INTO v_nb_doublon
    FROM transfert
    WHERE id_joueur = NEW.id_joueur
      AND id_future_equipe = NEW.id_future_equipe
      AND statut = "En attente";

    IF v_nb_doublon > 0 THEN
        SIGNAL SQLSTATE "45000"
        SET MESSAGE_TEXT = "Une demande en attente existe deja pour ce joueur vers ce club";
    END IF;

    /* on force le statut en attente pour obliger l'éxécution de p_valider_transfert 
    et la date à null pour ne pas créé d'incohérence */
    SET NEW.statut = "En attente";
    SET NEW.date_validation = NULL;
END;
$
DELIMITER ;

/* Samy Mehenni */
DROP TRIGGER IF EXISTS t_bf_up_transfert;
DELIMITER $
CREATE TRIGGER t_bf_up_transfert
BEFORE UPDATE
ON transfert FOR EACH ROW
BEGIN
    /* on bloque la modification d'un transfert deja traite */
    IF OLD.statut != "En attente" THEN
        SIGNAL SQLSTATE "45000"
        SET MESSAGE_TEXT = "Ce transfert a déjà été traité";
    END IF;

    /* on bloque une validation sans date de validation */
    IF NEW.statut = "Validé" AND NEW.date_validation IS NULL THEN
        SIGNAL SQLSTATE "45000"
        SET MESSAGE_TEXT = "La date de validation est obligatoire";
    END IF;
END;
$
DELIMITER ;

/* Samy Mehenni */
DROP EVENT IF EXISTS e_expirer_transferts;
DELIMITER $
/* on refuse automatiquement les demandes de transfert laisser en attente depuis plus d'un mois */
CREATE EVENT IF NOT EXISTS e_expirer_transferts
ON SCHEDULE EVERY 1 DAY STARTS NOW() + INTERVAL 1 DAY
ENABLE
DO
BEGIN
    UPDATE transfert
    SET statut = "Refusé"
    WHERE statut = "En attente" AND DATEDIFF(CURRENT_DATE(), date_transfert) > 30;
END;
$
DELIMITER ;