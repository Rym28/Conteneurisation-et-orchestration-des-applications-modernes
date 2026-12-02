import { useEffect, useState } from "react";
import { api } from "../api.js";
import { Chargement, Erreur } from "../components/Etat.jsx";

const VIDE = { prenom: "", nom: "", club: "", niveau: 5 };

export default function Joueurs() {
  const [joueurs, setJoueurs] = useState(null);
  const [form, setForm] = useState(VIDE);
  const [erreur, setErreur] = useState("");

  const charger = () => api.joueurs().then(setJoueurs).catch((e) => setErreur(e.message));
  useEffect(() => { charger(); }, []);

  const changer = (champ) => (e) => setForm({ ...form, [champ]: e.target.value });

  async function creer(e) {
    e.preventDefault();
    setErreur("");
    try {
      await api.creerJoueur({ ...form, club: form.club || null, niveau: Number(form.niveau) });
      setForm(VIDE);
      await charger();
    } catch (err) {
      setErreur(err.message);
    }
  }

  if (!joueurs) return erreur ? <Erreur message={erreur} /> : <Chargement />;

  return (
    <div className="deux-colonnes">
      <section className="carte">
        <h2>Joueurs ({joueurs.length})</h2>
        <ul className="liste">
          {joueurs.map((j) => (
            <li key={j.id}>
              <span>{j.prenom} {j.nom}</span>
              <span className="discret">{j.club} · niveau {j.niveau}</span>
            </li>
          ))}
        </ul>
      </section>

      <section className="carte">
        <h2>Nouveau joueur</h2>
        <form onSubmit={creer} className="formulaire">
          <label>Prénom<input value={form.prenom} onChange={changer("prenom")} required maxLength={60} /></label>
          <label>Nom<input value={form.nom} onChange={changer("nom")} required maxLength={60} /></label>
          <label>Club<input value={form.club} onChange={changer("club")} maxLength={80} /></label>
          <label>Niveau (1 à 10)<input type="number" min="1" max="10" value={form.niveau} onChange={changer("niveau")} required /></label>
          <button type="submit" className="principal">Ajouter</button>
        </form>
        <Erreur message={erreur} />
      </section>
    </div>
  );
}
