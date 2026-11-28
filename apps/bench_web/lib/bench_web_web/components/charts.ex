defmodule BenchWeb.Charts do
  @moduledoc """
  Small SVG charts for the leaderboard. No extra JavaScript dependency.
  """

  use Phoenix.Component

  attr :rows, :list, required: true

  def cost_score(assigns) do
    points =
      assigns.rows
      |> Enum.with_index()
      |> Enum.map(fn {row, index} ->
        %{
          x: number(row.avg_cost) || 0.0,
          y: number(row.avg_composite) || 0.0,
          label: row.model,
          index: index
        }
      end)

    assigns = assign(assigns, :points, points)

    ~H"""
    <div class="min-w-0">
      <svg
        viewBox="0 0 320 180"
        class="h-auto w-full max-w-full"
        role="img"
        aria-label="Cost versus score"
      >
        <defs>
          <linearGradient id="bench-grad" x1="0" y1="0" x2="1" y2="0">
            <stop offset="0%" stop-color="#1b3bff" />
            <stop offset="50%" stop-color="#5b2bff" />
            <stop offset="100%" stop-color="#1b3bff" />
          </linearGradient>
        </defs>
        <text x="14" y="86" font-size="12" fill="currentColor" transform="rotate(-90 14 86)">
          Score
        </text>
        <text x="168" y="174" text-anchor="middle" font-size="12" fill="currentColor">
          Cost
        </text>
        <line x1="36" y1="10" x2="36" y2="150" stroke="currentColor" stroke-opacity="0.3" />
        <line x1="36" y1="150" x2="310" y2="150" stroke="currentColor" stroke-opacity="0.3" />
        <circle
          :for={point <- @points}
          cx={36 + point.x * 1800}
          cy={150 - point.y * 130}
          r="5"
          fill="url(#bench-grad)"
        >
          <title>{point.label}</title>
        </circle>
      </svg>
      <ul class="mt-2 flex flex-wrap gap-x-3 gap-y-1 text-sm">
        <li :for={point <- @points} class="max-w-full break-all">{point.label}</li>
      </ul>
    </div>
    """
  end

  attr :rows, :list, required: true

  def tokens(assigns) do
    values = assigns.rows |> Enum.map(&number(&1.avg_tokens_per_sec)) |> Enum.reject(&is_nil/1)
    max_tps = if values == [], do: 1.0, else: Enum.max(values)
    assigns = assign(assigns, :max_tps, max(max_tps, 0.001))

    ~H"""
    <div class="min-w-0 space-y-3">
      <div :for={row <- @rows} class="min-w-0 space-y-1">
        <div class="flex items-baseline justify-between gap-3 text-sm">
          <span class="min-w-0 break-all">{row.model}</span>
          <span class="shrink-0 tabular-nums">{fmt(row.avg_tokens_per_sec)} tok/s</span>
        </div>
        <div class="h-2 rounded" style="background: var(--gh-0)">
          <div
            class="h-2 rounded"
            style={"width: #{width(row, @max_tps)}%; background: var(--grad-loop); background-size: 200% 100%;"}
          >
          </div>
        </div>
      </div>
    </div>
    """
  end

  defp width(row, max_tps) do
    value = number(row.avg_tokens_per_sec) || 0.0
    trunc(value / max_tps * 100)
  end

  defp number(nil), do: nil
  defp number(%Decimal{} = decimal), do: Decimal.to_float(decimal)
  defp number(number) when is_integer(number), do: number * 1.0
  defp number(number) when is_float(number), do: number

  def fmt(value), do: value |> number() |> format_float()

  defp format_float(nil), do: "—"
  defp format_float(number), do: :erlang.float_to_binary(number, decimals: 2)
end
