# Activités du module 1

Deux activités, dans l'ordre du cours : d'abord **Expliquez-le en 30 secondes** (diapositive 29), puis **Padel365 au crible** (diapositives 30, 31 et 33). Vos réponses restent dans votre navigateur, même si vous fermez la page. Les boutons **Copier** les mettent dans le presse-papiers : collez-les dans le chat.

---

## Activité 1 : Expliquez-le en 30 secondes

**Tour de parole · 5 minutes · tout le groupe.**

Une carte par personne : le formateur vous donne votre numéro. Quand c'est votre tour, allumez votre micro et expliquez votre notion **en 30 secondes**, avec un exemple Padel365, **sans dire le mot interdit**. La personne suivante vous pose une question, puis c'est à elle d'expliquer sa carte. Les autres réagissent dans le chat : 👍 si c'est compris, **?** sinon.

| Carte | Notion | Mot interdit | Ce qu'il faut expliquer | Diapositive pour vous aider |
| :---: | :--- | :--- | :--- | :---: |
| 1 | **Cattle** | « troupeau » | ce qui arrive quand une API de Padel365 tombe | 23 |
| 2 | **Facteur 3 · Configuration** | « variable » | où vit le mot de passe de la base, et pourquoi | 19 |
| 3 | **Déclaratif** | « restaurant » | comment on obtient trois copies de l'API | 18 |
| 4 | **Scale out** | « horizontal » | le samedi soir de Padel365 | 23 |
| 5 | **CaaS** | « conteneur » | ce que l'équipe gère encore, et ce qu'elle ne gère plus | 24 |
| 6 | **Loi de Conway** | « organigramme » | Padel365 développée par deux équipes | 22 |

Vous avez 30 secondes pour préparer votre explication : notez-la ici.

<div class="activite" markdown="0">
<table>
<thead><tr><th>Ma préparation</th><th>Ma réponse</th></tr></thead>
<tbody>
<tr><td>Ma carte</td><td><select data-act="e0-1-carte" aria-label="Ma carte"><option value="">choisir…</option><option>1. Cattle</option><option>2. Facteur 3 · Configuration</option><option>3. Déclaratif</option><option>4. Scale out</option><option>5. CaaS</option><option>6. Loi de Conway</option></select></td></tr>
<tr><td>Mon explication en 30 s (sans le mot interdit)</td><td><textarea data-act="e0-2-explication" rows="3" aria-label="Mon explication" placeholder="Chez Padel365, …"></textarea></td></tr>
<tr><td>Ma question pour la personne qui vient de parler</td><td><input type="text" data-act="e0-3-question" aria-label="Ma question" placeholder="Et si … ?"></td></tr>
</tbody>
</table>
<div class="act-bar">
<button type="button" class="md-button md-button--primary act-copy" data-scope="e0">Copier mon explication</button>
<span class="act-msg" aria-live="polite"></span>
</div>
</div>

---

## Activité 2 : Padel365 au crible

**Module 1 · 20 minutes · en équipe, sans clavier de terminal.**

**Objectif :** dire si Padel365 est prête pour le cloud. Vous travaillez en deux équipes de 3, chacune dans sa salle de sous-groupe.

| Manche | Question | Temps |
| :--- | :--- | :--- |
| 1 | Un extrait du dépôt : quel facteur des 12 facteurs ? | 8 min |
| 2 | Chaque élément de Padel365 : *pet* ou *cattle* ? | 4 min |
| 3 | Demain, dans le cloud : quel service, quel modèle ? | 8 min |

**Comment répondre :** remplissez les cases ci-dessous. À la fin de chaque manche, cliquez sur **Copier mes réponses** et collez-les dans le chat (ou sur le tableau blanc). Justifiez chaque choix en une phrase.

**C'est réussi si :** les 5 extraits sont reliés à un facteur, les 6 éléments sont classés, chaque élément a un service cloud et chaque choix est justifié.

??? tip "Pour vous aider : les rappels du cours"
    - **Les 12 facteurs** : diapositive 20 du [support de cours](cours.md).
    - **Pet ou cattle** : un *pet* est unique, soigné à la main, irremplaçable ; le *cattle* est un troupeau d'instances identiques qu'on remplace sans regret (diapositive 24).
    - **Les modèles** : IaaS (vous gérez la machine), CaaS (vous livrez des conteneurs), PaaS (vous livrez le code ou utilisez un service managé), FaaS (des fonctions), SaaS (un logiciel prêt à l'emploi) : diapositives 24 et 25.

---

### Manche 1 : un extrait, un facteur

Pour chaque extrait du dépôt Padel365, choisissez le facteur qu'il respecte, puis dites ce que cela permet.

<div class="activite" markdown="0">
<table>
<thead><tr><th>Extrait du dépôt Padel365</th><th>Quel facteur ?</th><th>Ce que cela permet</th></tr></thead>
<tbody>
<tr><td>1. <code>datasource.url</code>, surchargée par l'environnement</td>
<td><select data-act="m1-1-facteur" aria-label="Facteur, extrait 1"><option value="">choisir…</option><option>I Base de code</option><option>II Dépendances</option><option>III Configuration</option><option>IV Services externes</option><option>V Build, release, run</option><option>VI Processus sans état</option><option>VII Port</option><option>VIII Concurrence</option><option>IX Jetable</option><option>X Parité dev/prod</option><option>XI Logs</option><option>XII Processus d'administration</option></select></td>
<td><input type="text" data-act="m1-1-permet" aria-label="Ce que cela permet, extrait 1" placeholder="en une phrase"></td></tr>
<tr><td>2. <code>.env</code> ignoré par Git, <code>.env.example</code> versionné</td>
<td><select data-act="m1-2-facteur" aria-label="Facteur, extrait 2"><option value="">choisir…</option><option>I Base de code</option><option>II Dépendances</option><option>III Configuration</option><option>IV Services externes</option><option>V Build, release, run</option><option>VI Processus sans état</option><option>VII Port</option><option>VIII Concurrence</option><option>IX Jetable</option><option>X Parité dev/prod</option><option>XI Logs</option><option>XII Processus d'administration</option></select></td>
<td><input type="text" data-act="m1-2-permet" aria-label="Ce que cela permet, extrait 2" placeholder="en une phrase"></td></tr>
<tr><td>3. <code>V1__schema.sql</code>, joué au démarrage (Flyway)</td>
<td><select data-act="m1-3-facteur" aria-label="Facteur, extrait 3"><option value="">choisir…</option><option>I Base de code</option><option>II Dépendances</option><option>III Configuration</option><option>IV Services externes</option><option>V Build, release, run</option><option>VI Processus sans état</option><option>VII Port</option><option>VIII Concurrence</option><option>IX Jetable</option><option>X Parité dev/prod</option><option>XI Logs</option><option>XII Processus d'administration</option></select></td>
<td><input type="text" data-act="m1-3-permet" aria-label="Ce que cela permet, extrait 3" placeholder="en une phrase"></td></tr>
<tr><td>4. <code>server.shutdown: graceful</code></td>
<td><select data-act="m1-4-facteur" aria-label="Facteur, extrait 4"><option value="">choisir…</option><option>I Base de code</option><option>II Dépendances</option><option>III Configuration</option><option>IV Services externes</option><option>V Build, release, run</option><option>VI Processus sans état</option><option>VII Port</option><option>VIII Concurrence</option><option>IX Jetable</option><option>X Parité dev/prod</option><option>XI Logs</option><option>XII Processus d'administration</option></select></td>
<td><input type="text" data-act="m1-4-permet" aria-label="Ce que cela permet, extrait 4" placeholder="en une phrase"></td></tr>
<tr><td>5. Aucun <code>logging.file</code> : pas de fichier de journal</td>
<td><select data-act="m1-5-facteur" aria-label="Facteur, extrait 5"><option value="">choisir…</option><option>I Base de code</option><option>II Dépendances</option><option>III Configuration</option><option>IV Services externes</option><option>V Build, release, run</option><option>VI Processus sans état</option><option>VII Port</option><option>VIII Concurrence</option><option>IX Jetable</option><option>X Parité dev/prod</option><option>XI Logs</option><option>XII Processus d'administration</option></select></td>
<td><input type="text" data-act="m1-5-permet" aria-label="Ce que cela permet, extrait 5" placeholder="en une phrase"></td></tr>
</tbody>
</table>
<div class="act-bar">
<button type="button" class="md-button md-button--primary act-copy" data-scope="m1">Copier mes réponses (manche 1)</button>
<span class="act-msg" aria-live="polite"></span>
</div>
</div>

En équipe : 5 minutes, puis chaque équipe défend une ligne devant l'autre.

---

### Manches 2 et 3 : pet ou cattle, puis où dans le cloud ?

**Manche 2 :** pour chaque élément, choisissez *Pet* ou *Cattle*, puis votez **P** ou **C** dans le chat.
**Manche 3 :** choisissez le service qui l'accueillera demain, son modèle, et justifiez en une phrase.

<div class="activite" markdown="0">
<table>
<thead><tr><th>Élément de Padel365</th><th>Pet ou cattle ?</th><th>Demain, dans le cloud</th><th>Modèle</th><th>Pourquoi ?</th></tr></thead>
<tbody>
<tr><td>1. La VM du fondateur</td>
<td><select data-act="m2-1-petcattle" aria-label="Pet ou cattle, La VM du fondateur"><option value="">?</option><option>Pet</option><option>Cattle</option></select></td>
<td><input type="text" data-act="m3-1-cloud" aria-label="Demain dans le cloud, La VM du fondateur" placeholder="quel service ?"></td>
<td><select data-act="m3-1-modele" aria-label="Modèle, La VM du fondateur"><option value="">choisir…</option><option>IaaS</option><option>CaaS</option><option>PaaS</option><option>FaaS</option><option>SaaS</option><option>Service managé</option><option>Aucun (supprimé)</option></select></td>
<td><input type="text" data-act="m3-1-pourquoi" aria-label="Justification, La VM du fondateur" placeholder="parce que…"></td></tr>
<tr><td>2. L'API Spring Boot</td>
<td><select data-act="m2-2-petcattle" aria-label="Pet ou cattle, L'API Spring Boot"><option value="">?</option><option>Pet</option><option>Cattle</option></select></td>
<td><input type="text" data-act="m3-2-cloud" aria-label="Demain dans le cloud, L'API Spring Boot" placeholder="quel service ?"></td>
<td><select data-act="m3-2-modele" aria-label="Modèle, L'API Spring Boot"><option value="">choisir…</option><option>IaaS</option><option>CaaS</option><option>PaaS</option><option>FaaS</option><option>SaaS</option><option>Service managé</option><option>Aucun (supprimé)</option></select></td>
<td><input type="text" data-act="m3-2-pourquoi" aria-label="Justification, L'API Spring Boot" placeholder="parce que…"></td></tr>
<tr><td>3. Le frontend Nginx</td>
<td><select data-act="m2-3-petcattle" aria-label="Pet ou cattle, Le frontend Nginx"><option value="">?</option><option>Pet</option><option>Cattle</option></select></td>
<td><input type="text" data-act="m3-3-cloud" aria-label="Demain dans le cloud, Le frontend Nginx" placeholder="quel service ?"></td>
<td><select data-act="m3-3-modele" aria-label="Modèle, Le frontend Nginx"><option value="">choisir…</option><option>IaaS</option><option>CaaS</option><option>PaaS</option><option>FaaS</option><option>SaaS</option><option>Service managé</option><option>Aucun (supprimé)</option></select></td>
<td><input type="text" data-act="m3-3-pourquoi" aria-label="Justification, Le frontend Nginx" placeholder="parce que…"></td></tr>
<tr><td>4. La base PostgreSQL</td>
<td><select data-act="m2-4-petcattle" aria-label="Pet ou cattle, La base PostgreSQL"><option value="">?</option><option>Pet</option><option>Cattle</option></select></td>
<td><input type="text" data-act="m3-4-cloud" aria-label="Demain dans le cloud, La base PostgreSQL" placeholder="quel service ?"></td>
<td><select data-act="m3-4-modele" aria-label="Modèle, La base PostgreSQL"><option value="">choisir…</option><option>IaaS</option><option>CaaS</option><option>PaaS</option><option>FaaS</option><option>SaaS</option><option>Service managé</option><option>Aucun (supprimé)</option></select></td>
<td><input type="text" data-act="m3-4-pourquoi" aria-label="Justification, La base PostgreSQL" placeholder="parce que…"></td></tr>
<tr><td>5. Les photos des joueurs</td>
<td><select data-act="m2-5-petcattle" aria-label="Pet ou cattle, Les photos des joueurs"><option value="">?</option><option>Pet</option><option>Cattle</option></select></td>
<td><input type="text" data-act="m3-5-cloud" aria-label="Demain dans le cloud, Les photos des joueurs" placeholder="quel service ?"></td>
<td><select data-act="m3-5-modele" aria-label="Modèle, Les photos des joueurs"><option value="">choisir…</option><option>IaaS</option><option>CaaS</option><option>PaaS</option><option>FaaS</option><option>SaaS</option><option>Service managé</option><option>Aucun (supprimé)</option></select></td>
<td><input type="text" data-act="m3-5-pourquoi" aria-label="Justification, Les photos des joueurs" placeholder="parce que…"></td></tr>
<tr><td>6. Les courriels de résultats</td>
<td><select data-act="m2-6-petcattle" aria-label="Pet ou cattle, Les courriels de résultats"><option value="">?</option><option>Pet</option><option>Cattle</option></select></td>
<td><input type="text" data-act="m3-6-cloud" aria-label="Demain dans le cloud, Les courriels de résultats" placeholder="quel service ?"></td>
<td><select data-act="m3-6-modele" aria-label="Modèle, Les courriels de résultats"><option value="">choisir…</option><option>IaaS</option><option>CaaS</option><option>PaaS</option><option>FaaS</option><option>SaaS</option><option>Service managé</option><option>Aucun (supprimé)</option></select></td>
<td><input type="text" data-act="m3-6-pourquoi" aria-label="Justification, Les courriels de résultats" placeholder="parce que…"></td></tr>
</tbody>
</table>
<div class="act-bar">
<button type="button" class="md-button md-button--primary act-copy" data-scope="m2">Copier mes votes (manche 2)</button>
<button type="button" class="md-button md-button--primary act-copy" data-scope="m3">Copier mes réponses (manche 3)</button>
<span class="act-msg" aria-live="polite"></span>
</div>
</div>

---

<div class="activite" markdown="0">
<div class="act-bar">
<button type="button" class="md-button act-copy" data-scope="">Copier toutes mes réponses</button>
<button type="button" class="md-button act-clear">Effacer mes réponses</button>
<span class="act-msg" aria-live="polite"></span>
</div>
</div>

Les réponses attendues sont données par le formateur au débrief de chaque activité.
