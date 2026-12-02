package fr.padel365.match;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;

import java.util.List;

public interface MatchRepository extends JpaRepository<Match, Long> {

    /** Charge les 4 joueurs en une seule requête (évite le problème N+1). */
    @Query("""
            select m from Match m
              join fetch m.joueurA1 join fetch m.joueurA2
              join fetch m.joueurB1 join fetch m.joueurB2
            order by m.joueLe desc, m.id desc
            """)
    List<Match> toutAvecJoueurs();}
