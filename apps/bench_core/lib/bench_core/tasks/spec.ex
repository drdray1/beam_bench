defmodule BenchCore.Tasks.Spec do
  @moduledoc """
  A loaded task: prompt, fixture, patches, and check configuration.
  """

  defstruct [
    :id,
    :title,
    :fixture,
    :tier,
    :tags,
    :timeout_seconds,
    :allowed_paths,
    :prompt,
    :dir,
    :start_patch,
    :reference_patch,
    :checks
  ]

  @type t :: %__MODULE__{
          id: String.t(),
          title: String.t(),
          fixture: String.t(),
          tier: integer(),
          tags: [String.t()],
          timeout_seconds: integer(),
          allowed_paths: [String.t()],
          prompt: String.t(),
          dir: String.t(),
          start_patch: String.t() | nil,
          reference_patch: String.t() | nil,
          checks: map()
        }
end
