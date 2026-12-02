// Petits composants partagés : chargement, erreur, nom court

export function Chargement() {
  return <p className="discret">Chargement…</p>;
}

export function Erreur({ message }) {
  return message ? <p className="erreur" role="alert">{message}</p> : null;
}

export function nomCourt(joueur) {
  return `${joueur.prenom} ${joueur.nom.charAt(0)}.`;
}
