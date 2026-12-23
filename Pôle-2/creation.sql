/* Samy Mehenni */
CREATE TABLE equipe (
    id INT AUTO_INCREMENT,
    nom VARCHAR(255) NOT NULL,
    ville VARCHAR(255) NOT NULL,
    couleur_maillot VARCHAR(255),
    date_creation DATE,
    PRIMARY KEY (id),
    CONSTRAINT unq_equipe_nom_ville UNIQUE (nom, ville)
);

/* Samy Mehenni */
CREATE TABLE joueur (
    id INT AUTO_INCREMENT,
    nom VARCHAR(255) NOT NULL,
    prenom VARCHAR(255) NOT NULL,
    num_licence VARCHAR(255) NOT NULL,
    poste VARCHAR(255) NOT NULL,
    PRIMARY KEY (id),
    CONSTRAINT unq_joueur_num_licence UNIQUE (num_licence)
);

/* Samy Mehenni */
CREATE TABLE transfert (
    id INT AUTO_INCREMENT,
    date_transfert DATE NOT NULL,
    date_validation DATE NULL,
    statut VARCHAR(255) NOT NULL DEFAULT 'En attente',
    id_joueur INT NOT NULL,
    id_equipe_actuelle INT NULL,
    id_future_equipe INT NOT NULL,
    montant DECIMAL(10,2) NOT NULL,
    PRIMARY KEY (id),
    CONSTRAINT fk_transfert_id_joueur_joueur_id
        FOREIGN KEY (id_joueur) REFERENCES joueur(id),
    CONSTRAINT fk_transfert_id_equipe_actuelle_equipe_id
        FOREIGN KEY (id_equipe_actuelle) REFERENCES equipe(id),
    CONSTRAINT fk_transfert_id_future_equipe_equipe_id
        FOREIGN KEY (id_future_equipe) REFERENCES equipe(id),
    CONSTRAINT chk_transfert_statut
        CHECK (statut IN ("En attente", "Validé", "Refusé")),
    CONSTRAINT chk_transfert_date_validation_date_transfert
        CHECK (date_validation IS NULL OR date_validation >= date_transfert),
    INDEX idx_transfert_joueur_statut (id_joueur, statut)
);