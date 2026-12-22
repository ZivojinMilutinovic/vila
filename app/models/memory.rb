# Sažetak razgovora (Memories::Summarize) — pamćenje za pretplatnike: umesto celog razgovora u promptu ide
# sažetak + poslednjih N poruka. Osvežava se na svakih Memories::Summarize::EVERY poruka.
class Memory < ApplicationRecord
  belongs_to :conversation

  validates :summary, length: { maximum: 4000 }
end
