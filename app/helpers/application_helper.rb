module ApplicationHelper
  # Dugme za Google se prikazuje samo ako su ključevi u okruženju
  def google_oauth_configured?
    ENV["GOOGLE_CLIENT_ID"].present? && ENV["GOOGLE_CLIENT_SECRET"].present?
  end

  PLACEHOLDER_SVG = "data:image/svg+xml;utf8," + ERB::Util.url_encode(
    '<svg xmlns="http://www.w3.org/2000/svg" width="600" height="800"><rect width="600" height="800" fill="#34224a"/>' \
    '<circle cx="300" cy="330" r="150" fill="rgba(255,255,255,0.12)"/></svg>'
  )

  # Putanja slike (ActiveStorage) ili placeholder kad slike nema. Rasterske slike (i Fake PNG) idu kroz varijantu
  # da se ne servira original; SVG ne može kroz <img> sa ActiveStorage-a (servira se kao attachment), pa ostaje
  # samo kao rezerva za ručno dodate SVG fajlove.
  def photo_src(photo, size: [ 600, 800 ])
    return PLACEHOLDER_SVG unless photo&.image&.attached?

    blob = photo.image
    if blob.variable?
      rails_representation_path(blob.variant(resize_to_fill: size), only_path: true)
    else
      rails_blob_path(blob, only_path: true)
    end
  rescue StandardError
    PLACEHOLDER_SVG
  end

  def cover_src(character, size: [ 600, 800 ])
    photo_src(character.cover_photo, size: size)
  end

  def character_status_tag(character, round = nil)
    if character.eliminated?
      tag.span("eliminated", class: "tag eliminated")
    elsif round && character.immune_in?(round)
      tag.span("safe this week", class: "tag immune")
    elsif character.danger?
      tag.span("in danger", class: "tag danger")
    end
  end

  def ai_badge
    tag.span("AI", class: "tag ai", title: "This is an AI character, not a real person")
  end

  # Vreme u zoni showa na serveru, prepisano u lokalno vreme pregledača (localtime_controller)
  def local_time_tag(time, style: "datetime")
    tag.time(l(time, format: :short), datetime: time.iso8601, data: { controller: "localtime", localtime_style_value: style })
  end

  def time_ago(time)
    return "" unless time

    "#{time_ago_in_words(time)} ago"
  end
end
