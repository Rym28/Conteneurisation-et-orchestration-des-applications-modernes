package fr.padel365.joueur;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

import java.time.Instant;

@Entity
@Table(name = "joueurs")
public class Joueur {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(nullable = false, length = 60)
    private String prenom;

    @Column(nullable = false, length = 60)
    private String nom;

    @Column(length = 80)
    private String club;

    /** Niveau de 1 (débutant) à 10 (compétition), selon l'échelle des clubs. */
    @Column(nullable = false)
    private int niveau;

    @Column(name = "cree_le", nullable = false, updatable = false)
    private Instant creeLe = Instant.now();

    protected Joueur() {
        // requis par JPA
    }

    public Joueur(String prenom, String nom, String club, int niveau) {
        this.prenom = prenom;
        this.nom = nom;
        this.club = club;
        this.niveau = niveau;
    }

    /** Reconstitue un joueur existant (identifiant connu) : utilisé par les tests unitaires. */
    public Joueur(Long id, String prenom, String nom, String club, int niveau) {
        this(prenom, nom, club, niveau);
        this.id = id;
    }

    public Long getId() { return id; }
    public String getPrenom() { return prenom; }
    public String getNom() { return nom; }
    public String getClub() { return club; }
    public int getNiveau() { return niveau; }
    public Instant getCreeLe() { return creeLe; }

    public String nomComplet() {
        return prenom + " " + nom;
    }
}
