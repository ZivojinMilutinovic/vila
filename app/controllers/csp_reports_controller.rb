# Prijave CSP-a (config/initializers/content_security_policy.rb; preuzeto iz odvlasnika). Pregledač ih šalje sam, bez
# kolačića i CSRF tokena. U log ide samo ono što treba za popravku — direktiva, host blokiranog izvora i putanja
# strane bez query-ja (putanje sa tokenom se skraćuju). Telo veće od 8 KB se ne čita. Telo šalje bilo ko, pa u log ide
# samo ono što prođe uzak obrazac (inače „?"): bez novih redova i lažnih zapisa u logu.
class CspReportsController < ApplicationController
  skip_forgery_protection
  MAX_BODY = 8.kilobytes
  DIRECTIVE = /\A[a-z-]{1,40}\z/
  HOST = /\A[a-z0-9.-]{1,100}\z/i
  KEYWORDS = %w[inline eval data blob self wasm-eval trusted-types-policy].freeze
  # Putanje koje nose token (pravilo #8): /chat/<token> → /chat/…
  TOKEN_PATHS = %r{\A/(chat|reset-password)/.+}

  def create
    raw = request.body.read(MAX_BODY + 1).to_s
    report = parse(raw) if raw.bytesize <= MAX_BODY
    Rails.logger.warn("[CSP] #{summary(report)}") if report
    head :no_content
  end

  private

  def parse(raw)
    parsed = JSON.parse(raw)
    report = parsed["csp-report"] if parsed.is_a?(Hash)
    report if report.is_a?(Hash)
  rescue JSON::ParserError
    nil
  end

  def summary(report)
    directive = report["effective-directive"].presence || report["violated-directive"].to_s.split.first
    directive = "?" unless directive.to_s.match?(DIRECTIVE)
    "#{directive} blocked #{host_of(report['blocked-uri'])} on #{page_of(report['document-uri'])}"
  end

  def host_of(uri)
    return uri if KEYWORDS.include?(uri)

    host = URI.parse(uri.to_s).host.to_s
    host.match?(HOST) ? host : "?"
  rescue URI::Error   # i InvalidComponentError („mailto:a@b@c") — ne samo InvalidURIError
    "?"
  end

  def page_of(uri)
    path = URI.parse(uri.to_s).path.to_s.sub(TOKEN_PATHS, '/\1/…').first(100)
    path.match?(%r{\A/[\p{L}\p{N}/._~%…-]*\z}) ? path : "?"
  rescue URI::Error
    "?"
  end
end
