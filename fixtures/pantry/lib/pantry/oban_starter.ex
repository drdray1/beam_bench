defmodule Pantry.ObanStarter do
  @moduledoc """
  Starts Oban after the `oban_jobs` table exists.

  `mix ecto.migrate` boots the application before migrations run, and Oban
  refuses to start without its tables. This process retries until the
  migration has created them.
  """

  use GenServer

  def start_link(opts) do
    GenServer.start_link(__MODULE__, opts, name: __MODULE__)
  end

  @doc """
  Blocks until the Oban supervisor is up.
  """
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
        raise "Oban did not start before the timeout"
      end

      Process.sleep(50)
      do_await(deadline)
    end
  end
end
