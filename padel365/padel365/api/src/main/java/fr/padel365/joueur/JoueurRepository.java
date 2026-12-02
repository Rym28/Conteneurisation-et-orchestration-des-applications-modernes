package fr.padel365.joueur;

import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface JoueurRepository extends JpaRepository<Joueur, Long> {

    List<Joueur> findAllByOrderByNomAscPrenomAsc();
}
