# Content Security Policy — kao u odvlasnika: za sada SAMO PRIJAVA (Report-Only), pregledač ništa ne blokira.
# Skripte samo sa našeg servera i uz nonce (importmap ubacuje svoj inline JSON i modulepreload); nema
# JavaScript-a u HTML atributima (onclick/onchange — Stimulus akcije umesto toga). Stilovi dozvoljavaju inline.
# Spoljni izvori, svaki sa razlogom:
#   - slike: R2 (ActiveStorage preusmerava na potpisan link);
#   - forma: Google prijava (POST /auth/google_oauth2 preusmerava na accounts.google.com);
#   - connect: ActionCable (ws/wss na našem hostu) za Turbo Stream chat.
Rails.application.configure do
  config.content_security_policy do |policy|
    policy.default_src :self
    policy.script_src  :self
    policy.style_src   :self, :unsafe_inline
    policy.img_src     :self, :data, :blob, "https://*.r2.cloudflarestorage.com"
    policy.font_src    :self, :data
    policy.media_src   :self, "https://*.r2.cloudflarestorage.com"
    policy.connect_src :self, :wss, :ws
    policy.worker_src  :self, :blob
    policy.child_src   :self, :blob
    policy.object_src  :none
    policy.base_uri    :self
    policy.form_action :self, "https://accounts.google.com"
    policy.frame_ancestors :none
    policy.report_uri "/csp-report"
  end

  # Nonce samo za skripte (u style-src bi nonce poništio 'unsafe-inline' za style="…" atribute)
  config.content_security_policy_nonce_generator = ->(_request) { SecureRandom.base64(16) }
  config.content_security_policy_nonce_directives = %w[script-src]

  config.content_security_policy_report_only = true
end
