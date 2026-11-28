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
    <svg viewBox="0 0 320 180" class="w-full max-w-md" role="img" aria-label="Cost versus score">
      <line x1="36" y1="10" x2="36" y2="150" stroke="currentColor" stroke-opacity="0.3" />
      <line x1="36" y1="150" x2="310" y2="150" stroke="currentColor" stroke-opacity="0.3" />
      <circle
        :for={point <- @points}
        cx={36 + point.x * 1800}
        cy={150 - point.y * 130}
        r="5"
        fill="currentColor"
      >
        <title>{point.label}</title>
      </circle>
    </svg>
    """
  end

  attr :rows, :list, required: true

  def tokens(assigns) do
    values = assigns.rows |> Enum.map(&number(&1.avg_tokens_per_sec)) |> Enum.reject(&is_nil/1)
    max_tps = if values == [], do: 1.0, else: Enum.max(values)
    assigns = assign(assigns, :max_tps, max(max_tps, 0.001))

    ~H"""
    <div class="space-y-2">
      <div :for={row <- @rows} class="grid grid-cols-[1fr_8rem] items-center gap-2 text-sm">
        <div class="h-2 rounded bg-primary/80" style={"width: #{width(row, @max_tps)}%"}></div>
        <span class="tabular-nums">{fmt(row.avg_tokens_per_sec)} tok/s</span>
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
