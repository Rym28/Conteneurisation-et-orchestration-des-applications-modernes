package fr.padel365.classement;

import fr.padel365.config.DemoProperties;
import fr.padel365.joueur.JoueurService;
import fr.padel365.match.MatchService;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.server.ResponseStatusException;

import java.util.List;
import java.util.concurrent.ThreadLocalRandom;

@RestController
@RequestMapping("/api/classement")
public class ClassementController {

    private final JoueurService joueurService;
    private final MatchService matchService;
    private final ClassementService classementService;
    private final DemoProperties demo;

    public ClassementController(JoueurService joueurService, MatchService matchService,
                                ClassementService classementService, DemoProperties demo) {
        this.joueurService = joueurService;
        this.matchService = matchService;
        this.classementService = classementService;
        this.demo = demo;
    }

    @GetMapping
    public List<LigneClassement> classement() throws InterruptedException {
        // Pannes simulées pour les démonstrations d'observabilité (désactivées par défaut)
        if (demo.tauxErreurs() > 0 && ThreadLocalRandom.current().nextDouble() < demo.tauxErreurs()) {
            throw new ResponseStatusException(HttpStatus.SERVICE_UNAVAILABLE, "Panne simulée (padel365.demo.taux-erreurs)");
        }
        if (demo.latenceClassementMs() > 0) {
            Thread.sleep(demo.latenceClassementMs());
        }
        return classementService.classement(joueurService.lister(), matchService.lister());
    }
}
