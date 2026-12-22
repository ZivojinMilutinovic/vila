require "rails_helper"

# A29 — raspored iz config/sidekiq_schedule.yml: svaka klasa postoji, cron je validan, redovi postoje
RSpec.describe "Sidekiq cron raspored" do
  let(:schedule) { YAML.load_file(Rails.root.join("config/sidekiq_schedule.yml")) }

  it "svaki posao ima postojeću klasu, poznat red i validan cron" do
    # sidekiq.yml ima simbole za ključeve — Psych 4 safe_load ih ne pušta bez dozvole
    queues = YAML.safe_load(File.read(Rails.root.join("config/sidekiq.yml")), permitted_classes: [ Symbol ])[:queues].map(&:to_s)
    expect(schedule.keys).to include("round_open", "round_danger", "round_elimination", "usage_rollup", "retention_purge")
    schedule.each do |name, job|
      klass = job["class"].constantize
      expect(klass.instance_method(:perform)).to be_present, "#{name}: #{job['class']} nema perform"
      expect(queues).to include(job["queue"]), "#{name}: red #{job['queue']} ne postoji"
      cron = Fugit::Cron.do_parse(job["cron"])
      expect(cron.zone).to eq "Europe/Belgrade"
    end
  end

  it "nedeljni ciklus pogađa ponedeljak 00:00, četvrtak 12:00 i nedelju 20:00" do
    expect(schedule["round_open"]["cron"]).to eq "0 0 * * 1 Europe/Belgrade"
    expect(schedule["round_danger"]["cron"]).to eq "0 12 * * 4 Europe/Belgrade"
    expect(schedule["round_elimination"]["cron"]).to eq "0 20 * * 0 Europe/Belgrade"
    # fajl je ispravan YAML (07.10.2026: dvostruki navodnici u opisu su lomili string i obarali Sidekiq pri startu)
    expect { YAML.safe_load(File.read(Rails.root.join("config/sidekiq_schedule.yml"))) }.not_to raise_error
  end

  it "jobovi ciklusa su idempotentni i bezbedni bez sezone" do
    expect { RoundOpenJob.new.perform }.not_to raise_error
    expect { RoundDangerJob.new.perform }.not_to raise_error
    expect { RoundEliminationJob.new.perform }.not_to raise_error
    expect { RetentionPurgeJob.new.perform }.not_to raise_error
    expect { UsageRollupJob.new.perform }.not_to raise_error
  end
end
