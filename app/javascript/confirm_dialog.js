// Zamena za window.confirm u Turbo potvrdama.
//
// Podrazumevani `data-turbo-confirm` zove `window.confirm`, a browser tu prikazuje svoj
// prozor sa „localhost:3000 says…" i, što je gore, kvačicu „Don't allow … to prompt you
// again". Ako je korisnik jednom štiklira, `confirm()` od tada vraća `false` bez pitanja —
// i brisanje oglasa, naloga ili blacklist unosa prestaje da radi, bez ijedne poruke.
//
// Ovde koristimo <dialog> (nativni element, bez ijedne zavisnosti — zero-build).
// `method="dialog"` forma sama zatvara prozor i postavlja `returnValue` na vrednost dugmeta;
// ESC zatvara sa praznim returnValue, što se svodi na „odustani".
const confirmMethod = (message, _element, submitter) => {
  const dialog = document.getElementById("app-confirm")
  if (!dialog) return Promise.resolve(window.confirm(message))   // rezerva, da potvrda nikad ne izostane

  dialog.querySelector("[data-confirm-message]").textContent = message

  // Destruktivne radnje (dugme .btn-danger) dobijaju crveno dugme potvrde
  const ok = dialog.querySelector("[data-confirm-ok]")
  const destructive = submitter?.classList.contains("btn-danger")
  ok.classList.toggle("btn-danger", !!destructive)
  ok.classList.toggle("btn-primary", !destructive)
  ok.textContent = destructive ? "Yes, delete" : "Confirm"

  // ESC zatvara BEZ promene returnValue, pa bi ostalo "ok" od ranije potvrde na istoj strani i
  // ESC bi potvrdio radnju. Svako otvaranje kreće od „odustani".
  dialog.returnValue = ""
  dialog.showModal()

  return new Promise((resolve) => {
    dialog.addEventListener("close", () => resolve(dialog.returnValue === "ok"), { once: true })
  })
}

// Turbo 8: `Turbo.config.forms.confirm`. `setConfirmMethod` je zastareo (upozorenje u konzoli na svakoj
// strani) i biće uklonjen u nekoj od sledećih verzija — tada bi potvrde tiho pale na window.confirm.
if (window.Turbo.config?.forms) {
  window.Turbo.config.forms.confirm = confirmMethod
} else {
  window.Turbo.setConfirmMethod(confirmMethod)
}
