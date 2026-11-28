defmodule BenchWeb.RunsLive do
  @moduledoc "Every run, newest first."

  use BenchWeb, :live_view

  alias BenchCore.Runs
  alias BenchWeb.Responsive

  @impl true
  def mount(_params, _session, socket) do
    if connected?(socket), do: Phoenix.PubSub.subscribe(BenchCore.PubSub, "bench:dashboard")
    {:ok, assign(socket, :runs, Runs.list_runs())}
  end

  @impl true
  def handle_info({:attempt, _run_id, _status}, socket) do
    {:noreply, assign(socket, :runs, Runs.list_runs())}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash}>
      <.header>
        Runs
        <:subtitle>Each comparison of a model, a harness, and a machine.</:subtitle>
      </.header>

      <Responsive.data_table id="runs" rows={@runs} row_id={fn run -> "run-#{run.id}" end} empty="No runs yet.">
        <:col :let={run} label="Name">
          <.link navigate={~p"/runs/#{run.id}"} class="link inline-flex min-h-11 items-center break-words">
            {run.name || run.model}
          </.link>
        </:col>
        <:col :let={run} label="Model"><span class="break-all">{run.model}</span></:col>
        <:col :let={run} label="Harness">{run.harness}</:col>
        <:col :let={run} label="Status">{run.status}</:col>
        <:col :let={run} label="Hardware">{hardware(run)}</:col>
      </Responsive.data_table>
    </Layouts.app>
    """
  end

  defp hardware(%{hardware_profile: %{label: label}}), do: label
  defp hardware(_run), do: "—"
end
