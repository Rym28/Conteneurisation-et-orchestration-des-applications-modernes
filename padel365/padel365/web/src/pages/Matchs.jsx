import { useEffect, useState } from "react";
import { api } from "../api.js";
import { Chargement, Erreur, nomCourt } from "../components/Etat.jsx";

const VIDE = { joueLe: new Date().toISOString().slice(0, 10), lieu: "", joueurA1: "", joueurA2: "", joueurB1: "", joueurB2: "", score: "" };
const POSTES = [
  ["joueurA1", "Équipe A · joueur 1"], ["joueurA2", "Équipe A · joueur 2"],
  ["joueurB1", "Équipe B · joueur 1"], ["joueurB2", "Équipe B · joueur 2"],
];

export default function Matchs() {
  const [matchs, setMatchs] = useState(null);
  const [joueurs, setJoueurs] = useState([]);
  const [form, setForm] = useState(VIDE);
  const [erreur, setErreur] = useState("");
  const [message, setMessage] = useState("");

  const charger = () =>
    Promise.all([api.matchs(), api.joueurs()])
      .then(([m, j]) => { setMatchs(m); setJoueurs(j); })
      .catch((e) => setErreur(e.message));

  useEffect(() => { charger(); }, []);

  const changer = (champ) => (e) => setForm({ ...form, [champ]: e.target.value });

  async function enregistrer(e) {
    e.preventDefault();
    setErreur(""); setMessage("");
    try {
      const m = await api.enregistrerMatch({
        ...form,
        lieu: form.lieu || null,
        joueurA1: Number(form.joueurA1), joueurA2: Number(form.joueurA2),
        joueurB1: Number(form.joueurB1), joueurB2: Number(form.joueurB2),
      });
      setMessage(`Match enregistré : victoire de l'équipe ${m.gagnant}.`);
      setForm(VIDE);
      charger();
    } catch (err) {
      setErreur(err.message);
    }
  }

  if (!matchs) return erreur ? <Erreur message={erreur} /> : <Chargement />;

  return (
    <div className="deux-colonnes">
      <section className="carte">
        <h2>Nouveau match</h2>
        <form onSubmit={enregistrer} className="formulaire">
          <label>Date<input type="date" value={form.joueLe} onChange={changer("joueLe")} required /></label>
          <label>Lieu<input value={form.lieu} onChange={changer("lieu")} placeholder="Padel Club Centre" /></label>
          {POSTES.map(([champ, libelle]) => (
            <label key={champ}>
              {libelle}
              <select value={form[champ]} onChange={changer(champ)} required>
                <option value="">Choisir…</option>
                {joueurs.map((j) => (
                  <option key={j.id} value={j.id}>{j.prenom} {j.nom}</option>
                ))}
              </select>
            </label>
          ))}
          <label>
            Score (jeux de A puis de B)
            <input value={form.score} onChange={changer("score")} placeholder="6-4 3-6 7-5" required />
          </label>
          <button type="submit" className="principal">Enregistrer le match</button>
        </form>
        <Erreur message={erreur} />
        {message && <p className="succes" role="status">{message}</p>}
      </section>

      <section className="carte">
        <h2>Tous les matchs ({matchs.length})</h2>
        <table>
          <thead>
            <tr><th>Date</th><th>Lieu</th><th>Équipe A</th><th>Score</th><th>Équipe B</th></tr>
          </thead>
          <tbody>
            {matchs.map((m) => (
              <tr key={m.id}>
                <td>{new Date(m.joueLe).toLocaleDateString("fr-FR")}</td>
                <td className="discret">{m.lieu}</td>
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
