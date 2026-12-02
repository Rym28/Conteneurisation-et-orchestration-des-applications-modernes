// Déclenche l'alerte Padel365TauxErreursEleve (pratique 9.2).
// Activer d'abord les pannes simulées côté API, par exemple 20 % d'erreurs :
//   Helm/GitOps : api.demo.tauxErreurs: 0.2     Compose : DEMO_TAUX_ERREURS=0.2 dans .env
//   puis : k6 run charge/erreurs.js
import http from "k6/http";
import { sleep } from "k6";

const BASE = __ENV.BASE_URL || "http://localhost:8080";

export const options = { vus: 10, duration: "12m" }; // l'alerte attend 10 min (for: 10m)

export default function () {
  http.get(`${BASE}/api/classement`, { responseCallback: http.expectedStatuses(200, 503) });
  sleep(0.5);
}
