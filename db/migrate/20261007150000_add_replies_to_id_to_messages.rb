# Na koju korisničku poruku je lik odgovorio (poslednja korisnička u promptu). CharacterReplyJob po tome zna da li je
# na NJEGOVU poruku već odgovoreno — ranije je gledao „postoji li odgovor sa većim id-jem", pa je poruka poslata dok
# model generiše prethodni odgovor ostajala bez odgovora (nalaz 07.10.2026).
class AddRepliesToIdToMessages < ActiveRecord::Migration[8.1]
  def change
    add_column :messages, :replies_to_id, :bigint
    add_index :messages, [ :conversation_id, :replies_to_id ]
  end
end
