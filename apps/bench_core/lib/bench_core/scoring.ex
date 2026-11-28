defmodule BenchCore.Scoring do
  @moduledoc """
  Turns gate, hidden-test, and quality results into a composite score.

  The composite is zero unless the gates pass. Otherwise it is the hidden
  pass rate times a quality multiplier in `[0.5, 1.0]`. Raw inputs are kept
  on the attempt; this function does not drop them.
  """

  @doc """
  Returns `%{composite, pass_rate, gates_passed, quality_multiplier}`.
  """
  def score(grade, quality \\ %{}) do
    gates_passed = grade.compile_ok and grade.visible_ok
    total = max(grade.hidden_total, 0)
    passed = grade.hidden_passed
    pass_rate = if total == 0, do: if(grade.hidden_ok, do: 1.0, else: 0.0), else: passed / total

    multiplier = quality_multiplier(quality)
    composite = if gates_passed, do: Float.round(pass_rate * multiplier, 4), else: 0.0

    %{
      composite: composite,
      pass_rate: Float.round(pass_rate * 1.0, 4),
      gates_passed: gates_passed,
      quality_multiplier: multiplier
    }
  end

  @doc """
  pass@k for one task: 1 when any fully passing attempt exists, else 0.
  """
  def pass_at(pass_rates) when is_list(pass_rates) do
    if Enum.any?(pass_rates, &(&1 >= 1.0)), do: 1.0, else: 0.0
  end

  defp quality_multiplier(quality) do
    penalty =
      0.0
      |> penalize(Map.get(quality, :format_ok) == false, 0.05)
      |> penalize(Map.get(quality, :credo_delta, 0) > 0, 0.05)
      |> penalize(Map.get(quality, :out_of_scope, 0) > 0, 0.10)
      |> penalize(Map.get(quality, :diff_lines, 0) > 500, 0.05)

    max(0.5, 1.0 - penalty)
  end

  defp penalize(penalty, true, amount), do: penalty + amount
  defp penalize(penalty, _, _amount), do: penalty
end
