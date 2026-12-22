module Admin
  # Odobravanje slika: svaka slika prolazi čoveka (punoletan izgled, SFW, isto lice). `update` = odobri / vrati u red.
  class CharacterPhotosController < BaseController
    before_action :set_photo

    def update
      if params[:approve] == "1"
        @photo.update!(approved_at: Time.current, kind: params[:kind].presence_in(CharacterPhoto.kinds.keys) || @photo.kind)
        audit!("photo.approve", target: @photo)
      else
        @photo.update!(approved_at: nil)
        audit!("photo.unapprove", target: @photo)
      end
      redirect_to admin_character_path(@photo.character), notice: "Photo updated."
    end

    def destroy
      character = @photo.character
      @photo.destroy!
      audit!("photo.delete", target: character, metadata: { photo_id: params[:id] })
      redirect_to admin_character_path(character), notice: "Photo deleted."
    end

    private

    def set_photo
      @photo = CharacterPhoto.joins(:character).find_by!(id: params[:id], character_id: params[:character_id])
    end
  end
end
