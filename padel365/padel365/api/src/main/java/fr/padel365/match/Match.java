package fr.padel365.match;

import fr.padel365.joueur.Joueur;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.FetchType;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.ManyToOne;
import jakarta.persistence.Table;
import org.hibernate.annotations.JdbcTypeCode;
import org.hibernate.type.SqlTypes;

import java.time.Instant;
import java.time.LocalDate;
import java.util.List;

/** Un match de padel en double : équipe A (joueurs A1, A2) contre équipe B (joueurs B1, B2). */
@Entity
@Table(name = "matchs")
public class Match {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "joue_le", nullable = false)
    private LocalDate joueLe;

    @Column(length = 80)
    private String lieu;

    @ManyToOne(fetch = FetchType.LAZY, optional = false) @JoinColumn(name = "joueur_a1_id")
    private Joueur joueurA1;
    @ManyToOne(fetch = FetchType.LAZY, optional = false) @JoinColumn(name = "joueur_a2_id")
    private Joueur joueurA2;
    @ManyToOne(fetch = FetchType.LAZY, optional = false) @JoinColumn(name = "joueur_b1_id")
    private Joueur joueurB1;
    @ManyToOne(fetch = FetchType.LAZY, optional = false) @JoinColumn(name = "joueur_b2_id")
    private Joueur joueurB2;

    @Column(nullable = false, length = 20)
    private String score;

    // Sans @JdbcTypeCode, Hibernate 7 attend CHAR(1) pour un enum de longueur 1 ; le schéma Flyway utilise VARCHAR(1)
    @Enumerated(EnumType.STRING)
    @JdbcTypeCode(SqlTypes.VARCHAR)
    @Column(nullable = false, length = 1)
    private Equipe gagnant;

    @Column(name = "cree_le", nullable = false, updatable = false)
    private Instant creeLe = Instant.now();

    protected Match() {
        // requis par JPA
    }

    public Match(LocalDate joueLe, String lieu, Joueur a1, Joueur a2, Joueur b1, Joueur b2, Score score) {
        this.joueLe = joueLe;
        this.lieu = lieu;
        this.joueurA1 = a1;
        this.joueurA2 = a2;
        this.joueurB1 = b1;
        this.joueurB2 = b2;
        this.score = score.toString();
        this.gagnant = score.gagnant();
    }

    public Long getId() { return id; }
    public LocalDate getJoueLe() { return joueLe; }
    public String getLieu() { return lieu; }
    public Joueur getJoueurA1() { return joueurA1; }
    public Joueur getJoueurA2() { return joueurA2; }
    public Joueur getJoueurB1() { return joueurB1; }
    public Joueur getJoueurB2() { return joueurB2; }
    public String getScore() { return score; }
    public Equipe getGagnant() { return gagnant; }

    public List<Joueur> equipe(Equipe equipe) {
        return equipe == Equipe.A ? List.of(joueurA1, joueurA2) : List.of(joueurB1, joueurB2);
    }}
