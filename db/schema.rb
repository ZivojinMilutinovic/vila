# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_10_07_150000) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "active_storage_attachments", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.datetime "created_at", null: false
    t.string "name", null: false
    t.bigint "record_id", null: false
    t.string "record_type", null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", force: :cascade do |t|
    t.bigint "byte_size", null: false
    t.string "checksum"
    t.string "content_type"
    t.datetime "created_at", null: false
    t.string "filename", null: false
    t.string "key", null: false
    t.text "metadata"
    t.string "service_name", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "audit_logs", force: :cascade do |t|
    t.string "action", null: false
    t.bigint "admin_id", null: false
    t.datetime "created_at", null: false
    t.jsonb "metadata", default: {}, null: false
    t.string "reason"
    t.bigint "target_id"
    t.string "target_type"
    t.index ["admin_id"], name: "index_audit_logs_on_admin_id"
    t.index ["target_type", "target_id"], name: "index_audit_logs_on_target"
  end

  create_table "character_photos", force: :cascade do |t|
    t.datetime "approved_at"
    t.string "caption"
    t.bigint "character_id", null: false
    t.datetime "created_at", null: false
    t.integer "kind", default: 0, null: false
    t.integer "position", default: 0, null: false
    t.datetime "updated_at", null: false
    t.index ["character_id", "kind", "position"], name: "index_character_photos_on_character_id_and_kind_and_position"
    t.index ["character_id"], name: "index_character_photos_on_character_id"
  end

  create_table "characters", force: :cascade do |t|
    t.integer "age", null: false
    t.datetime "approved_at"
    t.text "bio"
    t.string "city"
    t.datetime "created_at", null: false
    t.datetime "eliminated_at"
    t.bigint "eliminated_round_id"
    t.bigint "entered_round_id"
    t.bigint "immune_round_id"
    t.string "language", default: "en", null: false
    t.integer "matches_count", default: 0, null: false
    t.string "model_override"
    t.string "name", null: false
    t.string "occupation"
    t.jsonb "persona", default: {}, null: false
    t.bigint "season_id"
    t.integer "selectivity", default: 3, null: false
    t.integer "status", default: 0, null: false
    t.string "tagline"
    t.integer "tier", default: 0, null: false
    t.datetime "updated_at", null: false
    t.index ["season_id", "status"], name: "index_characters_on_season_id_and_status"
    t.index ["season_id"], name: "index_characters_on_season_id"
    t.index ["status"], name: "index_characters_on_status"
  end

  create_table "conversations", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "match_id", null: false
    t.datetime "safety_flagged_at"
    t.string "token", null: false
    t.datetime "updated_at", null: false
    t.index ["match_id"], name: "index_conversations_on_match_id", unique: true
    t.index ["token"], name: "index_conversations_on_token", unique: true
  end

  create_table "matches", force: :cascade do |t|
    t.integer "affinity", default: 0, null: false
    t.bigint "character_id", null: false
    t.datetime "created_at", null: false
    t.string "ended_reason"
    t.datetime "last_message_at"
    t.integer "messages_count", default: 0, null: false
    t.integer "status", default: 0, null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.index ["character_id"], name: "index_matches_on_character_id"
    t.index ["user_id", "character_id"], name: "index_matches_on_user_id_and_character_id", unique: true
    t.index ["user_id", "status"], name: "index_matches_on_user_id_and_status"
    t.index ["user_id"], name: "index_matches_on_user_id"
  end

  create_table "memories", force: :cascade do |t|
    t.bigint "conversation_id", null: false
    t.datetime "created_at", null: false
    t.text "summary", default: "", null: false
    t.datetime "updated_at", null: false
    t.bigint "upto_message_id"
    t.index ["conversation_id"], name: "index_memories_on_conversation_id", unique: true
  end

  create_table "messages", force: :cascade do |t|
    t.text "body", null: false
    t.integer "completion_tokens", default: 0, null: false
    t.bigint "conversation_id", null: false
    t.decimal "cost_cents", precision: 12, scale: 6, default: "0.0", null: false
    t.datetime "created_at", null: false
    t.boolean "flagged", default: false, null: false
    t.integer "kind", default: 0, null: false
    t.integer "latency_ms"
    t.string "model"
    t.integer "prompt_tokens", default: 0, null: false
    t.string "provider"
    t.bigint "replies_to_id"
    t.integer "role", null: false
    t.datetime "updated_at", null: false
    t.index ["conversation_id", "created_at"], name: "index_messages_on_conversation_id_and_created_at"
    t.index ["conversation_id", "replies_to_id"], name: "index_messages_on_conversation_id_and_replies_to_id"
    t.index ["conversation_id"], name: "index_messages_on_conversation_id"
  end

  create_table "metric_events", force: :cascade do |t|
    t.integer "count", default: 0, null: false
    t.date "day", null: false
    t.jsonb "dimensions", default: {}, null: false
    t.string "kind", null: false
    t.index ["kind", "day", "dimensions"], name: "index_metric_events_on_kind_and_day_and_dimensions", unique: true
  end

  create_table "plans", force: :cascade do |t|
    t.boolean "alumni_access", default: false, null: false
    t.datetime "created_at", null: false
    t.string "currency", default: "EUR", null: false
    t.integer "daily_message_limit", null: false
    t.string "key", null: false
    t.integer "max_active_chats", null: false
    t.boolean "memory", default: false, null: false
    t.string "name", null: false
    t.integer "position", default: 0, null: false
    t.integer "price_cents", default: 0, null: false
    t.boolean "second_chance", default: false, null: false
    t.boolean "top_tier_access", default: false, null: false
    t.datetime "updated_at", null: false
    t.index ["key"], name: "index_plans_on_key", unique: true
  end

  create_table "round_results", force: :cascade do |t|
    t.bigint "character_id", null: false
    t.datetime "created_at", null: false
    t.integer "outcome", default: 0, null: false
    t.bigint "round_id", null: false
    t.integer "votes_count", default: 0, null: false
    t.index ["character_id"], name: "index_round_results_on_character_id"
    t.index ["round_id", "character_id"], name: "index_round_results_on_round_id_and_character_id", unique: true
    t.index ["round_id"], name: "index_round_results_on_round_id"
  end

  create_table "rounds", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.datetime "danger_at", null: false
    t.datetime "elimination_at", null: false
    t.integer "eliminations_count", default: 2, null: false
    t.integer "number", null: false
    t.bigint "season_id", null: false
    t.datetime "starts_at", null: false
    t.integer "status", default: 0, null: false
    t.datetime "updated_at", null: false
    t.index ["season_id", "number"], name: "index_rounds_on_season_id_and_number", unique: true
    t.index ["season_id"], name: "index_rounds_on_season_id"
    t.index ["status"], name: "index_rounds_on_status"
  end

  create_table "safety_events", force: :cascade do |t|
    t.bigint "conversation_id"
    t.datetime "created_at", null: false
    t.integer "kind", null: false
    t.bigint "message_id"
    t.datetime "reviewed_at"
    t.bigint "user_id", null: false
    t.index ["conversation_id"], name: "index_safety_events_on_conversation_id"
    t.index ["reviewed_at", "created_at"], name: "index_safety_events_on_reviewed_at_and_created_at"
    t.index ["user_id"], name: "index_safety_events_on_user_id"
  end

  create_table "seasons", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.date "ends_on"
    t.string "language", default: "en", null: false
    t.string "name", null: false
    t.integer "number", null: false
    t.date "starts_on"
    t.integer "status", default: 0, null: false
    t.datetime "updated_at", null: false
    t.index ["number"], name: "index_seasons_on_number", unique: true
  end

  create_table "subscriptions", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.datetime "ends_at"
    t.string "external_id"
    t.bigint "plan_id", null: false
    t.string "source", default: "manual", null: false
    t.datetime "starts_at", null: false
    t.integer "status", default: 0, null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.index ["plan_id"], name: "index_subscriptions_on_plan_id"
    t.index ["user_id", "status"], name: "index_subscriptions_on_user_id_and_status"
    t.index ["user_id"], name: "index_subscriptions_on_user_id"
  end

  create_table "swipes", force: :cascade do |t|
    t.bigint "character_id", null: false
    t.datetime "created_at", null: false
    t.integer "direction", null: false
    t.boolean "matched", default: false, null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.index ["character_id"], name: "index_swipes_on_character_id"
    t.index ["user_id", "character_id"], name: "index_swipes_on_user_id_and_character_id", unique: true
    t.index ["user_id"], name: "index_swipes_on_user_id"
  end

  create_table "usage_days", force: :cascade do |t|
    t.bigint "completion_tokens", default: 0, null: false
    t.decimal "cost_cents", precision: 12, scale: 6, default: "0.0", null: false
    t.datetime "created_at", null: false
    t.date "day", null: false
    t.integer "messages_count", default: 0, null: false
    t.bigint "prompt_tokens", default: 0, null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.index ["day"], name: "index_usage_days_on_day"
    t.index ["user_id", "day"], name: "index_usage_days_on_user_id_and_day", unique: true
    t.index ["user_id"], name: "index_usage_days_on_user_id"
  end

  create_table "users", force: :cascade do |t|
    t.datetime "age_confirmed_at"
    t.string "ban_reason"
    t.datetime "created_at", null: false
    t.string "email", null: false
    t.string "google_uid"
    t.datetime "last_active_at"
    t.string "nickname"
    t.datetime "onboarded_at"
    t.string "password_digest"
    t.integer "reputation", default: 0, null: false
    t.integer "role", default: 0, null: false
    t.string "signup_ip"
    t.string "source"
    t.integer "status", default: 0, null: false
    t.datetime "terms_accepted_at"
    t.string "terms_version"
    t.datetime "updated_at", null: false
    t.jsonb "vibe", default: {}, null: false
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["google_uid"], name: "index_users_on_google_uid", unique: true, where: "(google_uid IS NOT NULL)"
  end

  create_table "votes", force: :cascade do |t|
    t.bigint "character_id", null: false
    t.datetime "created_at", null: false
    t.bigint "round_id", null: false
    t.bigint "user_id", null: false
    t.date "voted_on", null: false
    t.index ["character_id"], name: "index_votes_on_character_id"
    t.index ["round_id", "character_id"], name: "index_votes_on_round_id_and_character_id"
    t.index ["round_id"], name: "index_votes_on_round_id"
    t.index ["user_id", "voted_on"], name: "index_votes_on_user_id_and_voted_on", unique: true
    t.index ["user_id"], name: "index_votes_on_user_id"
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "audit_logs", "users", column: "admin_id"
  add_foreign_key "character_photos", "characters"
  add_foreign_key "characters", "seasons"
  add_foreign_key "conversations", "matches"
  add_foreign_key "matches", "characters"
  add_foreign_key "matches", "users"
  add_foreign_key "memories", "conversations"
  add_foreign_key "messages", "conversations"
  add_foreign_key "round_results", "characters"
  add_foreign_key "round_results", "rounds"
  add_foreign_key "rounds", "seasons"
  add_foreign_key "safety_events", "conversations"
  add_foreign_key "safety_events", "users"
  add_foreign_key "subscriptions", "plans"
  add_foreign_key "subscriptions", "users"
  add_foreign_key "swipes", "characters"
  add_foreign_key "swipes", "users"
  add_foreign_key "usage_days", "users"
  add_foreign_key "votes", "characters"
  add_foreign_key "votes", "rounds"
  add_foreign_key "votes", "users"
end
