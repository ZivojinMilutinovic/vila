# Ograde od prvog dana (isti obrazac kao odvlasnika). U developmentu su limiti 10x veći da ne smetaju testiranju.
# Limiti po IP seku skripte; limiti PO NALOGU (poruke dnevno, glasovi) žive u kodu (Usage::Meter, Vote).
class Rack::Attack
  MULTIPLIER = Rails.env.development? ? 10 : 1

  # Prijava: 10 pokušaja / 10 min po IP (credential stuffing)
  throttle("login/ip", limit: 10 * MULTIPLIER, period: 10.minutes) do |req|
    req.ip if req.path == "/login" && req.post?
  end

  # Registracija: 5 naloga / sat po IP (skripta koja pravi naloge da bi trošila besplatne poruke)
  throttle("signup/ip", limit: 5 * MULTIPLIER, period: 1.hour) do |req|
    req.ip if req.path == "/signup" && req.post?
  end

  # Poruke u chatu: 120 / 10 min po IP — svaka košta pare (LLM), skripta ne sme da ih pumpa.
  # Glavni limit je po nalogu i planu (Usage::Meter), ovo je samo donji sloj.
  throttle("messages/ip", limit: 120 * MULTIPLIER, period: 10.minutes) do |req|
    req.ip if req.post? && req.path.match?(%r{\A/chat/[^/]+/messages\z})
  end

  # Swipe: 300 / 10 min po IP (deck se vrti ručno, ne skriptom)
  throttle("swipes/ip", limit: 300 * MULTIPLIER, period: 10.minutes) do |req|
    req.ip if req.post? && req.path == "/swipes"
  end

  # Prijave CSP-a: pregledač ih šalje sam — limit samo protiv zatrpavanja loga
  throttle("csp_report/ip", limit: 60 * MULTIPLIER, period: 5.minutes) do |req|
    req.ip if req.post? && req.path == "/csp-report"
  end

  # Globalno: 300 zahteva / 5 min po IP. Slike se NE broje (ActiveStorage redirect po slici).
  throttle("req/ip", limit: 300 * MULTIPLIER, period: 5.minutes) do |req|
    req.ip unless req.path.start_with?("/assets", "/rails/active_storage", "/cable")
  end

  # 429 sa stvarnim vremenom do isteka prozora
  self.throttled_responder = lambda do |req|
    match = req.env["rack.attack.match_data"] || {}
    period = match[:period].to_i
    retry_after = period.positive? ? period - (Time.now.to_i % period) : 60
    minutes = [ (retry_after / 60.0).ceil, 1 ].max
    body = <<~HTML
      <!DOCTYPE html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
      <title>Too many requests — vila</title>
      <style>body{font-family:system-ui,sans-serif;max-width:520px;margin:12vh auto;padding:0 20px;color:#f3eef7;background:#0d0b12;line-height:1.5}h1{font-size:1.4rem}</style>
      </head><body><h1>Too many requests</h1>
      <p>Too many requests came from your network in a short time. Try again in about #{minutes} min.</p>
      <p>If this keeps happening, let us know — you may be sharing an address with many other users (mobile network).</p>
      </body></html>
    HTML
    [ 429, { "Content-Type" => "text/html; charset=utf-8", "Retry-After" => retry_after.to_s }, [ body ] ]
  end
end
