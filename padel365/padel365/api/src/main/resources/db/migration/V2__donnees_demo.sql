-- Jeu de données de démonstration : 8 joueurs fictifs, 12 matchs

INSERT INTO joueurs (prenom, nom, club, niveau) VALUES
    ('Alekhandro', 'Ruiz',    'Padel Club Centre', 6),
    ('Léa',        'Martin',  'Padel Club Centre', 5),
    ('Hugo',       'Bernard', 'Smash Arena',       7),
    ('Inès',       'Dubois',  'Smash Arena',       6),
    ('Karim',      'Haddad',  'Bandeja Club',      5),
    ('Sofia',      'Moreau',  'Bandeja Club',      4),
    ('Yanis',      'Lefèvre', 'Padel Club Centre', 3),
    ('Chloé',      'Garnier', 'Smash Arena',       8);

-- Joueurs : 1 Alekhandro, 2 Léa, 3 Hugo, 4 Inès, 5 Karim, 6 Sofia, 7 Yanis, 8 Chloé
INSERT INTO matchs (joue_le, lieu, joueur_a1_id, joueur_a2_id, joueur_b1_id, joueur_b2_id, score, gagnant) VALUES
    (DATE '2026-09-05', 'Padel Club Centre', 1, 2, 3, 4, '6-4 3-6 7-5', 'A'),
    (DATE '2026-09-12', 'Smash Arena',       3, 8, 5, 6, '6-2 6-3',     'A'),
    (DATE '2026-09-19', 'Bandeja Club',      1, 7, 5, 6, '4-6 6-4 4-6', 'B'),
    (DATE '2026-09-26', 'Padel Club Centre', 2, 4, 7, 8, '6-7 6-4 6-3', 'A'),
    (DATE '2026-10-03', 'Smash Arena',       1, 3, 2, 8, '3-6 4-6',     'B'),
    (DATE '2026-10-10', 'Bandeja Club',      5, 6, 4, 7, '6-1 6-4',     'A'),
    (DATE '2026-10-17', 'Padel Club Centre', 1, 2, 5, 6, '7-6 6-4',     'A'),
    (DATE '2026-10-24', 'Smash Arena',       3, 4, 7, 8, '6-3 2-6 6-4', 'A'),
    (DATE '2026-10-31', 'Bandeja Club',      2, 6, 3, 5, '5-7 4-6',     'B'),
    (DATE '2026-11-07', 'Padel Club Centre', 1, 4, 3, 8, '6-4 6-4',     'A'),
    (DATE '2026-11-14', 'Smash Arena',       2, 7, 4, 5, '6-4 1-6 3-6', 'B'),
    (DATE '2026-11-21', 'Bandeja Club',      1, 8, 3, 6, '6-2 7-5',     'A');
