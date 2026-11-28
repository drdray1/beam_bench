defmodule BenchHarness.Adapter do
  @moduledoc """
  Contract for a coding harness.

  `prepare/1` may check that a CLI or endpoint is reachable.
  `run/1` edits `context.workdir` and returns a normalized trace.
  `collect/1` is optional extra bookkeeping after `run/1`.
  """

  @type context :: %{
          required(:workdir) => String.t(),
          required(:prompt) => String.t(),
          required(:model) => String.t(),
          optional(:task_id) => String.t(),
          optional(:timeout_seconds) => integer(),
          optional(:seed) => integer() | nil,
          optional(:temperature) => float() | nil,
          optional(:endpoint) => String.t() | nil
        }

  @type result :: %{
          trace: [map()],
          usage: map(),
          turns: non_neg_integer(),
          tool_calls: non_neg_integer()
        }

  @callback prepare(context()) :: :ok | {:error, term()}
  @callback run(context()) :: {:ok, result()} | {:error, term()}
  @callback collect(context()) :: :ok

  @optional_callbacks collect: 1
end
