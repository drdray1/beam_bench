defmodule BenchWeb.HeatmapLive do
  @moduledoc "Per-task scores."

  use BenchWeb, :live_view

  alias BenchCore.Runs
  alias BenchWeb.Charts

  @impl true
  def mount(_params, _session, socket) do
    {:ok, assign(socket, :cells, Runs.heatmap())}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash}>
      <.header>
        Tasks
        <:subtitle>Average composite by task, model, and harness.</:subtitle>
        <:actions>
          <.link navigate={~p"/"} class="btn">Leaderboard</.link>
        </:actions>
      </.header>
      <table class="table table-sm" id="heatmap">
        <thead>
          <tr>
            <th>Task</th>
            <th>Model</th>
            <th>Harness</th>
            <th>Score</th>
            <th>pass@1</th>
          </tr>
        </thead>
        <tbody>
          <tr :for={cell <- @cells} id={"cell-#{cell.task_id}-#{cell.model}-#{cell.harness}"}>
            <td>{cell.task_id}</td>
            <td>{cell.model}</td>
            <td>{cell.harness}</td>
            <td class={heat(cell.avg_composite)}>{Charts.fmt(cell.avg_composite)}</td>
            <td>{cell.pass_at_1}</td>
          </tr>
        </tbody>
      </table>
    </Layouts.app>
    """
  end

  defp heat(value) do
    score = Charts.fmt(value) |> Float.parse() |> elem_or_zero()

    cond do
      score >= 0.8 -> "bg-success/20"
      score >= 0.5 -> "bg-warning/20"
      true -> "bg-error/10"
    end
  end

  defp elem_or_zero({n, _}), do: n
  defp elem_or_zero(:error), do: 0.0
end
