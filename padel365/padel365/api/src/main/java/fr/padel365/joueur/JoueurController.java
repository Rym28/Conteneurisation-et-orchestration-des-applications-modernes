package fr.padel365.joueur;

import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

@RestController
@RequestMapping("/api/joueurs")
public class JoueurController {

    private final JoueurService joueurService;

    public JoueurController(JoueurService joueurService) {
        this.joueurService = joueurService;
    }

    @GetMapping
    public List<JoueurDto.Vue> lister() {
        return joueurService.lister().stream().map(JoueurDto.Vue::de).toList();
    }

    @GetMapping("/{id}")
    public JoueurDto.Vue trouver(@PathVariable Long id) {
        return JoueurDto.Vue.de(joueurService.trouver(id));
    }

    @PostMapping
    @ResponseStatus(HttpStatus.CREATED)
    public JoueurDto.Vue creer(@Valid @RequestBody JoueurDto.Creation demande) {
        return JoueurDto.Vue.de(joueurService.creer(demande));
    }}
