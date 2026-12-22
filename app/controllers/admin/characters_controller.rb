module Admin
  class CharactersController < BaseController
    before_action :set_character, only: %i[show edit update approve set_incoming retire immunity]

    STATUS_FILTERS = %w[draft incoming active danger eliminated retired].freeze

    def index
      scope = Character.includes(:photos).order(created_at: :desc)
      @status = params[:status].presence_in(STATUS_FILTERS)
      scope = scope.where(status: @status) if @status
      @pagy, @characters = pagy(scope, limit: 30)
      @counts = Character.group(:status).count
    end

    def show
      @round = Round.current
      @votes = @round ? @round.votes_for(@character) : 0
      @pending_photos = @character.photos.pending.count
    end

    def new
      @character = Character.new(age: 24, selectivity: 3, persona: { "interests" => [] })
    end

    def create
      @character = Character.new(character_params)
      if @character.save
        audit!("character.create", target: @character)
        redirect_to admin_character_path(@character), notice: "Character created as draft."
      else
        render :new, status: :unprocessable_entity
      end
    end

    def edit; end

    def update
      if @character.update(character_params)
        audit!("character.update", target: @character)
        redirect_to admin_character_path(@character), notice: "Saved."
      else
        render :edit, status: :unprocessable_entity
      end
    end

    # Odobrenje profila: draft -> incoming (ulazi sledećeg ponedeljka). Slike se odobravaju posebno.
    def approve
      unless @character.approvable?
        return redirect_to admin_character_path(@character), alert: "Approve at least one profile photo first — a contestant without a photo can't enter the villa."
      end

      @character.approve!
      audit!("character.approve", target: @character)
      redirect_to admin_character_path(@character), notice: "Approved — enters the villa at the next round open."
    end

    # Vraćanje u red za ulazak (npr. posle retire)
    def set_incoming
      @character.update!(status: :incoming)
      audit!("character.set_incoming", target: @character)
      redirect_to admin_character_path(@character), notice: "Queued for the next round."
    end

    def retire
      @character.update!(status: :retired)
      @character.matches.chat_open.find_each { |m| m.update!(status: :read_only, ended_reason: "retired") }
      audit!("character.retire", target: @character, reason: params[:reason].presence)
      redirect_to admin_character_path(@character), notice: "Retired. Open chats are now read-only."
    end

    # Ručni imunitet za tekuću rundu (kasnije: kolektivni imunitet kreditima)
    def immunity
      round = Round.current
      return redirect_to admin_character_path(@character), alert: "No live round." unless round

      @character.update!(immune_round_id: @character.immune_in?(round) ? nil : round.id)
      audit!("character.immunity", target: @character, metadata: { round_id: round.id, immune: @character.immune_in?(round) })
      redirect_to admin_character_path(@character), notice: "Immunity updated."
    end

    def generate
      count = params[:count].to_i.clamp(1, CharacterFactoryJob::MAX_PER_RUN)
      CharacterFactoryJob.perform_async(count)
      audit!("character.generate", metadata: { count: count })
      redirect_to admin_characters_path(status: "draft"), notice: "Generating #{count} characters in the background."
    end

    private

    def set_character
      @character = Character.find(params[:id])
    end

    def character_params
      permitted = params.require(:character).permit(:name, :age, :city, :occupation, :tagline, :bio, :selectivity,
                                                    :tier, :language, :model_override, :season_id,
                                                    :traits, :writing_style, :dislikes, :interests, :red_flags, :backstory)
      persona_fields = permitted.extract!(:traits, :writing_style, :dislikes, :interests, :red_flags, :backstory)
      persona = (@character&.persona || {}).dup
      persona["traits"] = split_list(persona_fields[:traits]) if persona_fields.key?(:traits)
      persona["dislikes"] = split_list(persona_fields[:dislikes]) if persona_fields.key?(:dislikes)
      persona["interests"] = split_list(persona_fields[:interests]) & Vibe::TAGS if persona_fields.key?(:interests)
      persona["red_flags"] = split_list(persona_fields[:red_flags]) if persona_fields.key?(:red_flags)
      persona["writing_style"] = persona_fields[:writing_style].to_s.strip if persona_fields.key?(:writing_style)
      persona["backstory"] = persona_fields[:backstory].to_s.strip if persona_fields.key?(:backstory)
      permitted.merge(persona: persona)
    end

    def split_list(value)
      value.to_s.split(/[,\n]/).map(&:strip).reject(&:blank?).uniq
    end
  end
end
