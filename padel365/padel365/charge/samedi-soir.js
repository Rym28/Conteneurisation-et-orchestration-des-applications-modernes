// Charge réaliste d'un samedi soir (pratiques 9.1 à 9.3)
//   k6 run charge/samedi-soir.js
//   BASE_URL=http://dev.padel365.local k6 run charge/samedi-soir.js
import http from "k6/http";
import { check, sleep } from "k6";

const BASE = __ENV.BASE_URL || "http://localhost:8080";

export const options = {
  stages: [
    { duration: "1m", target: 20 }, // montée
    { duration: "3m", target: 20 }, // plateau
    { duration: "30s", target: 0 }, // descente
  ],
  thresholds: {
    http_req_failed: ["rate<0.01"],
    http_req_duration: ["p(95)<500"],
  },
};

export default function () {
  const classement = http.get(`${BASE}/api/classement`);
  check(classement, { "classement 200": (r) => r.status === 200 });

  const matchs = http.get(`${BASE}/api/matchs`);
  check(matchs, { "matchs 200": (r) => r.status === 200 });

  const joueurs = http.get(`${BASE}/api/joueurs`);
  check(joueurs, { "joueurs 200": (r) => r.status === 200 });
  sleep(1);
}
