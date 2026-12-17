// Page « Activités » : les réponses restent dans le navigateur (localStorage), et un bouton les copie pour le chat.
(function () {
  var PREFIX = "mg918-activite:";

  function fields() { return document.querySelectorAll("[data-act]"); }

  function label(el) {
    var row = el.closest("tr");
    var first = row ? row.querySelector("td").textContent.trim() : "";
    var head = el.closest("table").querySelectorAll("th")[el.closest("td").cellIndex];
    return { row: first, col: head ? head.textContent.trim() : "" };
  }

  function texte(scope) {
    var noms = { e0: "Expliquez-le en 30 secondes", m1: "Manche 1 (facteurs)", m2: "Manche 2 (pet ou cattle)", m3: "Manche 3 (cloud)" };
    var parts = {}, ordre = [];
    fields().forEach(function (el) {
      var id = el.dataset.act, m = id.split("-")[0];
      if (scope && m !== scope) return;
      var v = (el.value || "").trim();
      if (!v) return;
      var l = label(el), cle = m + "|" + l.row;
      if (!parts[cle]) { parts[cle] = []; ordre.push(cle); }
      parts[cle].push(l.col + " : " + v);
    });
    var out = [], courant = "";
    ordre.forEach(function (cle) {
      var m = cle.split("|")[0];
      if (m !== courant) { out.push("== " + noms[m] + " =="); courant = m; }
      out.push(cle.split("|")[1] + " → " + parts[cle].join(" ; "));
    });
    return out.join("\n");
  }

  function message(btn, txt) {
    var msg = btn.parentNode.querySelector(".act-msg");
    if (!msg) return;
    msg.textContent = txt;
    setTimeout(function () { msg.textContent = ""; }, 4000);
  }

  function copier(txt, btn) {
    if (!txt) { message(btn, "Rien à copier : remplissez d'abord les cases."); return; }
    function secours() {
      var t = document.createElement("textarea");
      t.value = txt; document.body.appendChild(t); t.select();
      try { document.execCommand("copy"); message(btn, "Copié : collez dans le chat."); }
      catch (e) { message(btn, "Copie impossible : sélectionnez le texte à la main."); }
      document.body.removeChild(t);
    }
    if (navigator.clipboard && window.isSecureContext) {
      navigator.clipboard.writeText(txt).then(function () { message(btn, "Copié : collez dans le chat."); }, secours);
    } else { secours(); }
  }

  function init() {
    var els = fields();
    if (!els.length) return;
    els.forEach(function (el) {
      if (el.dataset.ready) return;
      el.dataset.ready = "1";
      var v = null;
      try { v = localStorage.getItem(PREFIX + el.dataset.act); } catch (e) {}
      if (v !== null) el.value = v;
      var save = function () { try { localStorage.setItem(PREFIX + el.dataset.act, el.value); } catch (e) {} };
      el.addEventListener("input", save);
      el.addEventListener("change", save);
    });
    document.querySelectorAll(".act-copy").forEach(function (btn) {
      if (btn.dataset.ready) return;
      btn.dataset.ready = "1";
      btn.addEventListener("click", function () { copier(texte(btn.dataset.scope), btn); });
    });
    document.querySelectorAll(".act-clear").forEach(function (btn) {
      if (btn.dataset.ready) return;
      btn.dataset.ready = "1";
      btn.addEventListener("click", function () {
        if (!confirm("Effacer toutes vos réponses de cette page ?")) return;
        fields().forEach(function (el) {
          el.value = "";
          try { localStorage.removeItem(PREFIX + el.dataset.act); } catch (e) {}
        });
        message(btn, "Réponses effacées.");
      });
    });
  }

  if (window.document$ && window.document$.subscribe) window.document$.subscribe(init);
  else document.addEventListener("DOMContentLoaded", init);
})();
