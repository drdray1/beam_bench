defmodule BenchCore.Repo.Migrations.CreateBenchResults do
  use Ecto.Migration

  def change do
    create table(:hardware_profiles) do
      add :label, :string, null: false
      add :gpu_model, :string
      add :gpu_vram_mb, :integer
      add :gpu_driver, :string
      add :cuda_version, :string
      add :cpu, :string
      add :ram_mb, :integer
      add :os, :string
      add :inference_server, :string
      add :inference_version, :string
      add :quantization, :string
      add :context_length, :integer
      add :prompt_tokens_per_sec, :float
      add :gen_tokens_per_sec, :float
      add :ttft_ms, :float
      add :raw, :map, null: false, default: %{}

      timestamps(type: :utc_datetime)
    end

    create index(:hardware_profiles, [:label])

    create table(:runs) do
      add :name, :string
      add :status, :string, null: false, default: "pending"
      add :model, :string, null: false
      add :harness, :string, null: false
      add :executor, :string, null: false, default: "local"
      add :seed, :integer
      add :temperature, :float
      add :k, :integer, null: false, default: 1
      add :tasks, {:array, :string}, null: false, default: []
      add :hardware_profile_id, references(:hardware_profiles, on_delete: :nilify_all)

      timestamps(type: :utc_datetime)
    end

    create index(:runs, [:status])
    create index(:runs, [:model, :harness])

    create table(:attempts) do
      add :run_id, references(:runs, on_delete: :delete_all), null: false
      add :task_id, :string, null: false
      add :status, :string, null: false, default: "queued"
      add :k_index, :integer, null: false, default: 1
      add :gates, :map, null: false, default: %{}
      add :hidden_passed, :integer, null: false, default: 0
      add :hidden_total, :integer, null: false, default: 0
      add :pass_rate, :float, null: false, default: 0.0
      add :quality, :map, null: false, default: %{}
      add :efficiency, :map, null: false, default: %{}
      add :composite, :float, null: false, default: 0.0
      add :cost_usd, :float
      add :wall_ms, :integer
      add :tokens_per_sec, :float
      add :input_tokens, :integer
      add :output_tokens, :integer
      add :diff, :text
      add :log, :text
      add :error, :text

      timestamps(type: :utc_datetime)
    end

    create index(:attempts, [:run_id])
    create index(:attempts, [:task_id])
    create index(:attempts, [:status])

    create table(:trace_events) do
      add :attempt_id, references(:attempts, on_delete: :delete_all), null: false
      add :seq, :integer, null: false
      add :kind, :string, null: false
      add :payload, :map, null: false, default: %{}

      timestamps(type: :utc_datetime, updated_at: false)
    end

    create index(:trace_events, [:attempt_id, :seq])

    create table(:metrics) do
      add :attempt_id, references(:attempts, on_delete: :delete_all), null: false
      add :name, :string, null: false
      add :value, :float
      add :unit, :string

      timestamps(type: :utc_datetime, updated_at: false)
    end

    create index(:metrics, [:attempt_id, :name])

    create table(:workers) do
      add :name, :string, null: false
      add :token_hint, :string
      add :hardware_profile_id, references(:hardware_profiles, on_delete: :nilify_all)
      add :last_seen_at, :utc_datetime
      add :status, :string, null: false, default: "idle"

      timestamps(type: :utc_datetime)
    end
  end
end
