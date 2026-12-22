# ActionCable nosi SAMO Turbo Stream broadcast-e sa potpisanim imenom (turbo_stream_from) — identitet nije potreban:
# niko ne može da se pretplati na chat bez potpisa iz strane koju je sam dobio.
module ApplicationCable
  class Connection < ActionCable::Connection::Base
  end
end
