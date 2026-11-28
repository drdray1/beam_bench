defmodule BenchWeb.LeaderboardLive do
  @moduledoc "Model × harness × hardware leaderboard."

  use BenchWeb, :live_view

  alias BenchCore.Runs
  alias BenchWeb.Charts

  @impl true
  def mount(_params, _session, socket) do
    if connected?(socket), do: Phoenix.PubSub.subscribe(BenchCore.PubSub, "bench:dashboard")
    {:ok, load(socket)}
  end

  @impl true
  def handle_info({:attempt, _run_id, _status}, socket) do
    {:noreply, load(socket)}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash}>
      <section class="hero-bench">
        <div class="orb" aria-hidden="true"></div>
        <div class="hero-copy">
          <p class="eyebrow">
            <b :if={@running > 0}></b>
            {if @running > 0, do: "#{@running} running", else: "Public benchmark"}
          </p>
          <h1 class="hero-title">
            <span class="ln"><span class="ln-in" style="--i:0">Score the</span></span>
            <span class="ln"><span class="ln-in grad-text" style="--i:1">model.</span></span>
          </h1>
          <p class="lede">The same Phoenix tasks, scored across harnesses and machines.</p>
          <div class="gh-stats">
            <div class="gh-stat">
              <strong id={"stat-rows-#{@rows_n}"}>{@rows_n}</strong>
              <span>entries</span>
            </div>
            <div class="gh-stat">
              <strong id={"stat-live-#{@running}"}>{@running}</strong>
              <span>live</span>
            </div>
          </div>
        </div>
      </section>

      <div class="mq" aria-hidden="true">
        <div class="mq-track">
          <span>Models</span><span>Harnesses</span><span>Hardware</span><span>Hidden tests</span>
          <span>Models</span><span>Harnesses</span><span>Hardware</span><span>Hidden tests</span>
        </div>
      </div>

      <.live_component module={BenchWeb.CopyPromptLive} id="copy-prompt" />

      <div class="grid min-w-0 gap-8 lg:grid-cols-2">
        <section class="min-w-0">
          <h2 class="mb-2 font-semibold">Cost versus score</h2>
          <Charts.cost_score rows={@rows} />
        </section>
        <section class="min-w-0">
          <h2 class="mb-2 font-semibold">Generation speed</h2>
          <Charts.tokens rows={@rows} />
        </section>
      </div>

      <p :if={@rows == []} id="leaderboard-empty" class="row-meta">
        No completed attempts yet. Run mix bench.seed or mix bench.run.
      </p>
      <div class="rows" id="leaderboard">
        <div :for={{row, index} <- Enum.with_index(@rows, 1)} class="row" id={row_id(row)}>
          <span class="n">{index |> Integer.to_string() |> String.pad_leading(2, "0")}</span>
          <div class="min-w-0">
            <div class="t break-words">{row.model}</div>
            <p class="row-meta break-words">
              {row.harness} · {row.hardware || "—"} · {Charts.fmt(row.avg_composite)}
            </p>
          </div>
          <span class="go" aria-hidden="true">→</span>
        </div>
      </div>
    </Layouts.app>
    """
  end

  defp load(socket) do
    rows = Runs.leaderboard()
    running = Runs.list_runs() |> Enum.count(&(&1.status == "running"))
    assign(socket, rows: rows, rows_n: length(rows), running: running)
  end

  defp row_id(row), do: "row-#{row.model}-#{row.harness}-#{row.hardware}"
end
