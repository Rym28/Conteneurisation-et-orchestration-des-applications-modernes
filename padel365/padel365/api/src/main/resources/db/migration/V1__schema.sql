-- Schéma initial de Padel365 (géré par Flyway)

CREATE TABLE joueurs (
    id       BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    prenom   VARCHAR(60)  NOT NULL,
    nom      VARCHAR(60)  NOT NULL,
    club     VARCHAR(80),
    niveau   INTEGER      NOT NULL CHECK (niveau BETWEEN 1 AND 10),
    cree_le  TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

CREATE TABLE matchs (
    id            BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    joue_le       DATE        NOT NULL,
    lieu          VARCHAR(80),
    joueur_a1_id  BIGINT      NOT NULL REFERENCES joueurs (id),
    joueur_a2_id  BIGINT      NOT NULL REFERENCES joueurs (id),
    joueur_b1_id  BIGINT      NOT NULL REFERENCES joueurs (id),
    joueur_b2_id  BIGINT      NOT NULL REFERENCES joueurs (id),
    score         VARCHAR(20) NOT NULL,
    gagnant       VARCHAR(1)  NOT NULL CHECK (gagnant IN ('A', 'B')),
    cree_le       TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

CREATE INDEX idx_matchs_joue_le ON matchs (joue_le DESC);
CREATE INDEX idx_matchs_a1 ON matchs (joueur_a1_id);
CREATE INDEX idx_matchs_a2 ON matchs (joueur_a2_id);
CREATE INDEX idx_matchs_b1 ON matchs (joueur_b1_id);
CREATE INDEX idx_matchs_b2 ON matchs (joueur_b2_id);
