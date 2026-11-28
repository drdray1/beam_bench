defmodule BenchWeb.WorkersLive do
  @moduledoc "Remote workers that have registered with the coordinator."

  use BenchWeb, :live_view

  alias BenchCore.Runs
  alias BenchWeb.Responsive

  @impl true
  def mount(_params, _session, socket) do
    {:ok, assign(socket, :workers, Runs.list_workers())}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash}>
      <.header>
        Workers
        <:subtitle>Hosts polling the coordinator for attempts.</:subtitle>
      </.header>

      <Responsive.data_table
        id="workers"
        rows={@workers}
        row_id={fn worker -> "worker-#{worker.id}" end}
        empty="No workers have registered."
      >
        <:col :let={worker} label="Name"><span class="break-all">{worker.name}</span></:col>
        <:col :let={worker} label="Status">{worker.status}</:col>
        <:col :let={worker} label="Last seen">{worker.last_seen_at || "—"}</:col>
        <:col :let={worker} label="Hardware">{hardware(worker)}</:col>
      </Responsive.data_table>
    </Layouts.app>
    """
  end

  defp hardware(%{hardware_profile: %{label: label}}), do: label
  defp hardware(_worker), do: "—"
end
