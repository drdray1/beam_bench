defmodule BenchWeb.HeatmapLive do
  @moduledoc "Per-task scores."

  use BenchWeb, :live_view

  alias BenchCore.Runs
  alias BenchWeb.Charts
  alias BenchWeb.Responsive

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
      <.header>
        Tasks
        <:subtitle>Average composite by task, model, and harness.</:subtitle>
      </.header>

      <.live_component
        module={BenchWeb.CopyPromptLive}
        id="copy-prompt"
        title="Copy a prompt for a task"
        blurb="Pick a task, harness, and model. The prompt tells the agent how to run just that work."
      />

      <div class="heat-scroll" id="heat-grid">
        <div class="heat-grid" style={"--cols: #{length(@tasks)}"}>
          <span></span>
          <span :for={task <- @tasks} class="heat-name" title={task}>{task}</span>
          <%= for model <- @models do %>
            <span class="heat-name" title={model}>{model}</span>
            <i
              :for={task <- @tasks}
              class={"gh-c l#{level(@lookup, model, task)}"}
              title={"#{model} · #{task}"}
            >
            </i>
          <% end %>
        </div>
      </div>

      <Responsive.data_table id="heatmap" rows={@cells} row_id={&row_id/1}>
        <:col :let={cell} label="Task"><span class="break-all">{cell.task_id}</span></:col>
        <:col :let={cell} label="Model"><span class="break-all">{cell.model}</span></:col>
        <:col :let={cell} label="Harness">{cell.harness}</:col>
        <:col :let={cell} label="Score">
          <span class={["inline-block rounded px-2 py-1", heat(cell.avg_composite)]}>
            {Charts.fmt(cell.avg_composite)}
          </span>
        </:col>
        <:col :let={cell} label="pass@1">{cell.pass_at_1}</:col>
      </Responsive.data_table>
    </Layouts.app>
    """
  end

  defp load(socket) do
    cells = Runs.heatmap()
    tasks = cells |> Enum.map(& &1.task_id) |> Enum.uniq() |> Enum.sort()
    models = cells |> Enum.map(& &1.model) |> Enum.uniq() |> Enum.sort()

    lookup =
      cells
      |> Enum.group_by(&{&1.model, &1.task_id})
      |> Map.new(fn {key, group} ->
        scores = Enum.map(group, &score/1)
        {key, Enum.sum(scores) / max(length(scores), 1)}
      end)

    assign(socket, cells: cells, tasks: tasks, models: models, lookup: lookup)
  end

  defp row_id(cell), do: "cell-#{cell.task_id}-#{cell.model}-#{cell.harness}"

  defp level(lookup, model, task) do
    case Map.get(lookup, {model, task}) do
      nil -> 0
      score when score >= 0.85 -> 3
      score when score >= 0.6 -> 2
      score when score > 0 -> 1
      _ -> 0
    end
  end

  defp score(cell) do
    case Charts.fmt(cell.avg_composite) |> Float.parse() do
      {n, _} -> n
      :error -> 0.0
    end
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
