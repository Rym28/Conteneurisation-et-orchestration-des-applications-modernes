import { useEffect, useState } from "react";
import { api } from "../api.js";
import { Chargement, Erreur, nomCourt } from "../components/Etat.jsx";

export default function Tableau() {
  const [classement, setClassement] = useState(null);
  const [matchs, setMatchs] = useState([]);
  const [erreur, setErreur] = useState("");

  useEffect(() => {
    Promise.all([api.classement(), api.matchs()])
      .then(([c, m]) => {
        setClassement(c);
        setMatchs(m);
      })
      .catch((e) => setErreur(e.message));
  }, []);

  if (erreur) return <Erreur message={erreur} />;
  if (!classement) return <Chargement />;

  const leader = classement[0];

  return (
    <div className="grille">
      <section className="carte chiffres">
        <div>
          <strong>{classement.length}</strong>
          <span>joueurs</span>
        </div>
        <div>
          <strong>{matchs.length}</strong>
          <span>matchs joués</span>
        </div>
        <div>
          <strong>{leader ? leader.joueur : "—"}</strong>
          <span>en tête du classement</span>
        </div>
      </section>

      <section className="carte large">
        <h2>Classement</h2>
        <p className="discret">3 points par victoire, 1 point par match joué et perdu.</p>
        <table>
          <thead>
            <tr>
              <th>#</th><th>Joueur</th><th>Club</th>
              <th className="nombre">Matchs</th><th className="nombre">V</th>
              <th className="nombre">D</th><th className="nombre">% victoires</th>
              <th className="nombre">Points</th>
            </tr>
          </thead>
          <tbody>
            {classement.map((l) => (
              <tr key={l.joueurId}>
                <td>{l.rang}</td>
                <td>{l.joueur}</td>
                <td className="discret">{l.club}</td>
                <td className="nombre">{l.matchs}</td>
                <td className="nombre">{l.victoires}</td>
                <td className="nombre">{l.defaites}</td>
                <td className="nombre">{l.ratio} %</td>
                <td className="nombre"><strong>{l.points}</strong></td>
              </tr>
            ))}
          </tbody>
        </table>
      </section>

      <section className="carte large">
        <h2>Derniers matchs</h2>
        <table>
          <thead>
            <tr><th>Date</th><th>Équipe A</th><th>Score</th><th>Équipe B</th></tr>
          </thead>
          <tbody>
            {matchs.slice(0, 5).map((m) => (
              <tr key={m.id}>
                <td>{new Date(m.joueLe).toLocaleDateString("fr-FR")}</td>
                <td className={m.gagnant === "A" ? "gagnant" : ""}>{m.equipeA.map(nomCourt).join(" / ")}</td>
                <td className="score">{m.score}</td>
                <td className={m.gagnant === "B" ? "gagnant" : ""}>{m.equipeB.map(nomCourt).join(" / ")}</td>
              </tr>
            ))}
          </tbody>
        </table>
      </section>
    </div>
  );
}
