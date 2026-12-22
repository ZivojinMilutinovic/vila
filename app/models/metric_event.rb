# Dnevni zbir jedne vrste događaja (Analytics::Track). Bez korisnika, IP adrese i kolačića.
class MetricEvent < ApplicationRecord
  scope :of, ->(kind, range) { where(kind: kind.to_s, day: range) }

  # { [vrednost dimenzije, ...] => zbir } za jednu ili više dimenzija
  def self.sum_by(*keys)
    group(*keys.map { |k| Arel.sql(connection.quote_column_name("dimensions") + "->>" + connection.quote(k.to_s)) })
      .sum(:count)
  end
end
