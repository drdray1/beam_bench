defmodule BenchWeb.LeaderboardLive do
  @moduledoc "Model × harness × hardware leaderboard."

  use BenchWeb, :live_view

  alias BenchCore.Runs
  alias BenchWeb.Charts

  @impl true
  def mount(_params, _session, socket) do
    {:ok, assign(socket, :rows, Runs.leaderboard())}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash}>
      <.header>
        beam_bench
        <:subtitle>Model, harness, and hardware on the same tasks.</:subtitle>
        <:actions>
          <.link navigate={~p"/tasks"} class="btn btn-primary">Task heatmap</.link>
        </:actions>
      </.header>

      <div class="grid gap-8 lg:grid-cols-2">
        <section>
          <h2 class="mb-2 font-semibold">Cost versus score</h2>
          <Charts.cost_score rows={@rows} />
        </section>
        <section>
          <h2 class="mb-2 font-semibold">Generation speed</h2>
          <Charts.tokens rows={@rows} />
        </section>
      </div>

      <table class="table" id="leaderboard">
        <thead>
          <tr>
            <th>Model</th>
            <th>Harness</th>
            <th>Hardware</th>
            <th>Score</th>
            <th>Pass rate</th>
            <th>Cost</th>
            <th>tok/s</th>
            <th></th>
          </tr>
        </thead>
        <tbody>
          <tr :for={row <- @rows} id={"row-#{row.model}-#{row.harness}-#{row.hardware}"}>
            <td>{row.model}</td>
            <td>{row.harness}</td>
            <td>{row.hardware}</td>
            <td>{Charts.fmt(row.avg_composite)}</td>
            <td>{Charts.fmt(row.avg_pass_rate)}</td>
            <td>{Charts.fmt(row.avg_cost)}</td>
            <td>{Charts.fmt(row.avg_tokens_per_sec)}</td>
            <td></td>
          </tr>
          <tr :if={@rows == []} id="leaderboard-empty">
            <td colspan="8">No completed attempts yet. Run <code>mix bench.seed</code> or <code>mix bench.run</code>.</td>
          </tr>
        </tbody>
      </table>
    </Layouts.app>
    """
  end
end
