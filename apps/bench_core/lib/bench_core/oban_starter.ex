defmodule BenchCore.ObanStarter do
  @moduledoc """
  Starts Oban once its migrations exist.

  `mix ecto.migrate` boots the application before the migration runs.
  """

  use GenServer

  def start_link(opts), do: GenServer.start_link(__MODULE__, opts, name: __MODULE__)

  @doc "Blocks until Oban is running."
  def await!(timeout \\ 5_000) do
    deadline = System.monotonic_time(:millisecond) + timeout
    do_await(deadline)
  end

  @impl true
  def init(opts) do
    send(self(), :boot)
    {:ok, opts}
  end

  @impl true
  def handle_info(:boot, opts) do
    case start_oban(opts) do
      {:ok, pid} ->
        Process.link(pid)
        {:noreply, pid}

      :retry ->
        Process.send_after(self(), :boot, 100)
        {:noreply, opts}
    end
  end

  defp start_oban(opts) do
    case Oban.start_link(opts) do
      {:ok, pid} -> {:ok, pid}
      {:error, {:already_started, pid}} -> {:ok, pid}
    end
  rescue
    RuntimeError -> :retry
  end

  defp do_await(deadline) do
    if Oban.whereis(Oban) do
      :ok
    else
      if System.monotonic_time(:millisecond) > deadline do
        raise "Oban did not start"
      end

      Process.sleep(50)
      do_await(deadline)
    end
  end
end
