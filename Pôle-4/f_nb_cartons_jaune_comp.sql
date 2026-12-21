DROP FUNCTION IF EXISTS f_nb_cartons_jaune_comp
DELIMITER $
CREATE FUNCTION f_nb_cartons_jaune_comp(
    in_id_joueur INT UNSIGNED,
    in_id_competition INT UNSIGNED
)