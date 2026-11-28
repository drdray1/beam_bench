defmodule BenchWeb.RunLive do
  @moduledoc "One run, updated over PubSub while attempts finish."

  use BenchWeb, :live_view

  alias BenchCore.Runs

  @impl true
  def mount(%{"id" => id}, _session, socket) do
    if connected?(socket), do: Phoenix.PubSub.subscribe(BenchCore.PubSub, "runs:#{id}")
    {:ok, assign(socket, :run, Runs.get_run!(id))}
  end

  @impl true
  def handle_info({:attempt, _id, _status}, socket) do
    {:noreply, assign(socket, :run, Runs.get_run!(socket.assigns.run.id))}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash}>
      <.header>
        {@run.name || @run.model}
        <:subtitle>{@run.model} · {@run.harness} · {@run.status}</:subtitle>
      </.header>
      <table class="table" id="attempts">
        <thead>
          <tr>
            <th>Task</th>
            <th>Status</th>
            <th>Score</th>
            <th>Pass</th>
          </tr>
        </thead>
        <tbody>
          <tr :for={attempt <- @run.attempts} id={"attempt-#{attempt.id}"}>
            <td><.link navigate={~p"/attempts/#{attempt.id}"} class="link">{attempt.task_id}</.link></td>
            <td>{attempt.status}</td>
            <td>{attempt.composite}</td>
            <td>{attempt.hidden_passed}/{attempt.hidden_total}</td>
          </tr>
        </tbody>
      </table>
    </Layouts.app>
    """
  end
end
