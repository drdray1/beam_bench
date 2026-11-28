defmodule BenchCore.DataCase do
  @moduledoc false

  use ExUnit.CaseTemplate

  using do
    quote do
      alias BenchCore.Repo
      import Ecto.Query
    end
  end

  alias Ecto.Adapters.SQL.Sandbox

  setup tags do
    pid = Sandbox.start_owner!(BenchCore.Repo, shared: not tags[:async])
    on_exit(fn -> Sandbox.stop_owner(pid) end)
    :ok
  end
end
