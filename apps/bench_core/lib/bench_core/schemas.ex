defmodule BenchCore.HardwareProfile do
  @moduledoc "A machine that ran one or more attempts."

  use Ecto.Schema
  import Ecto.Changeset

  schema "hardware_profiles" do
    field :label, :string
    field :gpu_model, :string
    field :gpu_vram_mb, :integer
    field :gpu_driver, :string
    field :cuda_version, :string
    field :cpu, :string
    field :ram_mb, :integer
    field :os, :string
    field :inference_server, :string
    field :inference_version, :string
    field :quantization, :string
    field :context_length, :integer
    field :prompt_tokens_per_sec, :float
    field :gen_tokens_per_sec, :float
    field :ttft_ms, :float
    field :raw, :map, default: %{}

    timestamps(type: :utc_datetime)
  end

  def changeset(profile, attrs) do
    profile
    |> cast(attrs, [
      :label,
      :gpu_model,
      :gpu_vram_mb,
      :gpu_driver,
      :cuda_version,
      :cpu,
      :ram_mb,
      :os,
      :inference_server,
      :inference_version,
      :quantization,
      :context_length,
      :prompt_tokens_per_sec,
      :gen_tokens_per_sec,
      :ttft_ms,
      :raw
    ])
    |> validate_required([:label])
  end
end

defmodule BenchCore.Run do
  @moduledoc "One comparison: a model, a harness, and a set of tasks."

  use Ecto.Schema
  import Ecto.Changeset

  schema "runs" do
    field :name, :string
    field :status, :string, default: "pending"
    field :model, :string
    field :harness, :string
    field :executor, :string, default: "local"
    field :seed, :integer
    field :temperature, :float
    field :k, :integer, default: 1
    field :tasks, {:array, :string}, default: []

    belongs_to :hardware_profile, BenchCore.HardwareProfile
    has_many :attempts, BenchCore.Attempt

    timestamps(type: :utc_datetime)
  end

  def changeset(run, attrs) do
    run
    |> cast(attrs, [
      :name,
      :status,
      :model,
      :harness,
      :executor,
      :seed,
      :temperature,
      :k,
      :tasks,
      :hardware_profile_id
    ])
    |> validate_required([:model, :harness, :status])
  end
end

defmodule BenchCore.Attempt do
  @moduledoc "One try at one task."

  use Ecto.Schema
  import Ecto.Changeset

  schema "attempts" do
    field :task_id, :string
    field :status, :string, default: "queued"
    field :k_index, :integer, default: 1
    field :gates, :map, default: %{}
    field :hidden_passed, :integer, default: 0
    field :hidden_total, :integer, default: 0
    field :pass_rate, :float, default: 0.0
    field :quality, :map, default: %{}
    field :efficiency, :map, default: %{}
    field :composite, :float, default: 0.0
    field :cost_usd, :float
    field :wall_ms, :integer
    field :tokens_per_sec, :float
    field :input_tokens, :integer
    field :output_tokens, :integer
    field :diff, :string
    field :log, :string
    field :error, :string

    belongs_to :run, BenchCore.Run
    has_many :trace_events, BenchCore.TraceEvent
    has_many :metrics, BenchCore.Metric

    timestamps(type: :utc_datetime)
  end

  def changeset(attempt, attrs) do
    attempt
    |> cast(attrs, [
      :run_id,
      :task_id,
      :status,
      :k_index,
      :gates,
      :hidden_passed,
      :hidden_total,
      :pass_rate,
      :quality,
      :efficiency,
      :composite,
      :cost_usd,
      :wall_ms,
      :tokens_per_sec,
      :input_tokens,
      :output_tokens,
      :diff,
      :log,
      :error
    ])
    |> validate_required([:run_id, :task_id, :status])
  end
end

defmodule BenchCore.TraceEvent do
  @moduledoc "One normalized JSONL event from a harness."

  use Ecto.Schema
  import Ecto.Changeset

  schema "trace_events" do
    field :seq, :integer
    field :kind, :string
    field :payload, :map, default: %{}

    belongs_to :attempt, BenchCore.Attempt

    timestamps(type: :utc_datetime, updated_at: false)
  end

  def changeset(event, attrs) do
    event
    |> cast(attrs, [:attempt_id, :seq, :kind, :payload])
    |> validate_required([:attempt_id, :seq, :kind])
  end
end

defmodule BenchCore.Metric do
  @moduledoc "A raw numeric metric stored beside the composite score."

  use Ecto.Schema
  import Ecto.Changeset

  schema "metrics" do
    field :name, :string
    field :value, :float
    field :unit, :string

    belongs_to :attempt, BenchCore.Attempt

    timestamps(type: :utc_datetime, updated_at: false)
  end

  def changeset(metric, attrs) do
    metric
    |> cast(attrs, [:attempt_id, :name, :value, :unit])
    |> validate_required([:attempt_id, :name])
  end
end

defmodule BenchCore.WorkerRecord do
  @moduledoc "A remote worker that has registered with the coordinator."

  use Ecto.Schema
  import Ecto.Changeset

  schema "workers" do
    field :name, :string
    field :token_hint, :string
    field :last_seen_at, :utc_datetime
    field :status, :string, default: "idle"

    belongs_to :hardware_profile, BenchCore.HardwareProfile

    timestamps(type: :utc_datetime)
  end

  def changeset(worker, attrs) do
    worker
    |> cast(attrs, [:name, :token_hint, :last_seen_at, :status, :hardware_profile_id])
    |> validate_required([:name])
  end
end
