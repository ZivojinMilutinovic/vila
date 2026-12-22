class ApplicationMailer < ActionMailer::Base
  # Pošiljalac se vezuje za FINALNI domen (SPF/DKIM/DMARC), koji još nije odabran — zato ENV, ne hardkod.
  default from: ENV["MAIL_FROM"].presence || "vila <no-reply@vila.example>"
  layout "mailer"

  after_action :log_dev_copy, unless: -> { Rails.env.production? }

  private

  # U dev-u se mejl renderuje ali NIGDE ne šalje (delivery_method :test). Red `[EMAIL][DEV]` u logu je dokaz
  # da je ceo lanac (kontroler → deliver_later → Sidekiq → render) prošao.
  def log_dev_copy
    return if message.to.blank?

    Rails.logger.info("[EMAIL][DEV] to #{message.to.join(', ')}: #{message.subject}\n#{text_preview}")
  end

  def text_preview
    part = message.multipart? ? message.text_part : message
    part&.decoded.to_s.strip
  end
end
