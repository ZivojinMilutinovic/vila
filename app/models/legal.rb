# Pravni tekstovi: JEDAN izvor istine za podatke o operateru i verzije dokumenata (kao u odvlasnika).
# Čitaju ga stranice terms/privacy (PagesController) i registracija (beleženje prihvatanja Uslova).
# Beta: platformu vodi fizičko lice; podaci DOO se upisuju ovde kad se osnuje, uz novu verziju oba teksta.
module Legal
  OPERATOR = {
    name:    "vila (working title)",
    status:  "sole proprietor (beta)",
    place:   "Niš, Serbia",
    email:   "hello@vila.example"
  }.freeze

  # Svaka izmena teksta = nova verzija + datum. users.terms_version pokazuje KOJU je ko prihvatio.
  DOCS = {
    terms:   { version: "0.1", effective_on: Date.new(2026, 10, 7) },
    privacy: { version: "0.1", effective_on: Date.new(2026, 10, 7) }
  }.freeze

  def self.terms_version
    DOCS[:terms][:version]
  end
end
