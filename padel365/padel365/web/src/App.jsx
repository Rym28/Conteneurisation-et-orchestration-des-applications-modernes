import { useEffect, useState } from "react";
import { api } from "./api.js";
import Tableau from "./pages/Tableau.jsx";
import Matchs from "./pages/Matchs.jsx";
import Joueurs from "./pages/Joueurs.jsx";

const ONGLETS = [
  { id: "tableau", libelle: "Classement", Page: Tableau },
  { id: "matchs", libelle: "Matchs", Page: Matchs },
  { id: "joueurs", libelle: "Joueurs", Page: Joueurs },
];

export default function App() {
  const [onglet, setOnglet] = useState("tableau");
  const [version, setVersion] = useState(null);

  useEffect(() => {
    api.version().then(setVersion).catch(() => setVersion(null));
  }, []);

  const { Page } = ONGLETS.find((o) => o.id === onglet);

  return (
    <div className="app">
      <header className="entete">
        <div className="marque">
          <span className="logo" aria-hidden="true">●</span>
          <div>
            <h1>Padel365</h1>
            <p>Les matchs et le classement du club</p>
          </div>
        </div>
        <nav aria-label="Navigation principale">
          {ONGLETS.map((o) => (
            <button
              key={o.id}
              className={o.id === onglet ? "onglet actif" : "onglet"}
              aria-current={o.id === onglet ? "page" : undefined}
              onClick={() => setOnglet(o.id)}
            >
              {o.libelle}
            </button>
          ))}
        </nav>
      </header>

      <main>
        <Page />
      </main>

      <footer>
        {version ? `${version.application} ${version.version} · commit ${version.commit}` : "API injoignable"}
      </footer>
    </div>
  );
}
