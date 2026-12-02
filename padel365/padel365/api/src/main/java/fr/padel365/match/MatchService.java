package fr.padel365.match;

import fr.padel365.commun.RegleMetierException;
import fr.padel365.commun.RessourceIntrouvableException;
import fr.padel365.joueur.Joueur;
import fr.padel365.joueur.JoueurService;
import io.micrometer.core.instrument.Counter;
import io.micrometer.core.instrument.MeterRegistry;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.HashSet;
import java.util.List;
import java.util.Set;

@Service
@Transactional(readOnly = true)
public class MatchService {

    private final MatchRepository matchs;
    private final JoueurService joueurService;
    /** Exposé dans Prometheus sous le nom padel365_matchs_enregistres_total (chapitre 9). */
    private final Counter matchsEnregistres;

    public MatchService(MatchRepository matchs, JoueurService joueurService, MeterRegistry registry) {
        this.matchs = matchs;
        this.joueurService = joueurService;
        this.matchsEnregistres = Counter.builder("padel365.matchs.enregistres")
                .description("Nombre de matchs enregistrés depuis le démarrage")
                .register(registry);
    }

    public List<Match> lister() {
        return matchs.toutAvecJoueurs();
    }

    public Match trouver(Long id) {
        return matchs.findById(id).orElseThrow(() -> new RessourceIntrouvableException("Match", id));
    }

    @Transactional
    public Match enregistrer(MatchDto.Creation demande) {
        List<Long> ids = List.of(demande.joueurA1(), demande.joueurA2(), demande.joueurB1(), demande.joueurB2());
        Set<Long> distincts = new HashSet<>(ids);
        if (distincts.size() != 4) {
            throw new RegleMetierException("Un match oppose 4 joueurs différents");
        }
        Joueur a1 = joueurService.trouver(demande.joueurA1());
        Joueur a2 = joueurService.trouver(demande.joueurA2());
        Joueur b1 = joueurService.trouver(demande.joueurB1());
        Joueur b2 = joueurService.trouver(demande.joueurB2());

        Match match = matchs.save(new Match(demande.joueLe(), demande.lieu(), a1, a2, b1, b2, Score.lire(demande.score())));
        matchsEnregistres.increment();
        return match;
    }
}
