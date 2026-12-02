// Appels à l'API Padel365 (même origine : /api est relayé par Nginx ou par Vite)

async function appeler(chemin, options = {}) {
  const reponse = await fetch(`/api${chemin}`, {
    headers: { "Content-Type": "application/json" },
    ...options,
  });
  if (reponse.status === 204) return null;
  const corps = await reponse.json().catch(() => null);
  if (!reponse.ok) {
    // Réponses d'erreur au format problem+json (RFC 9457)
    const champs = corps?.champs ? " : " + Object.values(corps.champs).join(", ") : "";
    throw new Error((corps?.detail || `Erreur ${reponse.status}`) + champs);
  }
  return corps;
}

export const api = {
  version: () => appeler("/version"),
  classement: () => appeler("/classement"),
  joueurs: () => appeler("/joueurs"),
  creerJoueur: (joueur) => appeler("/joueurs", { method: "POST", body: JSON.stringify(joueur) }),
  matchs: () => appeler("/matchs"),
  enregistrerMatch: (match) => appeler("/matchs", { method: "POST", body: JSON.stringify(match) }),
};
