# Nijedan spec ne sme da izađe na mrežu: LLM i generisanje slika idu kroz Fake adaptere (Ai.provider,
# Images::Generator). Pokušaj pravog HTTP poziva = WebMock::NetConnectNotAllowedError, test pada — ne troši pare.
require "webmock/rspec"
WebMock.disable_net_connect!(allow_localhost: true)
