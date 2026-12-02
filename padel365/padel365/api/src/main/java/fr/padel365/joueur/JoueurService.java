package fr.padel365.joueur;

import fr.padel365.commun.RessourceIntrouvableException;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

@Service
@Transactional(readOnly = true)
public class JoueurService {

    private final JoueurRepository joueurs;

    public JoueurService(JoueurRepository joueurs) {
        this.joueurs = joueurs;
    }

    public List<Joueur> lister() {
        return joueurs.findAllByOrderByNomAscPrenomAsc();
    }

    public Joueur trouver(Long id) {
        return joueurs.findById(id).orElseThrow(() -> new RessourceIntrouvableException("Joueur", id));
    }

    @Transactional
    public Joueur creer(JoueurDto.Creation demande) {
        return joueurs.save(new Joueur(demande.prenom().trim(), demande.nom().trim(),
                demande.club() == null ? null : demande.club().trim(), demande.niveau()));
    }
}
