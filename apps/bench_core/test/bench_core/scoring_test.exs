defmodule BenchCore.ScoringTest do
  use ExUnit.Case, async: true

  alias BenchCore.Checks
  alias BenchCore.Scoring

  test "gates zero the composite" do
    grade = %Checks{
      compile_ok: false,
      visible_ok: true,
      hidden_ok: true,
      hidden_passed: 2,
      hidden_total: 2
    }

    assert Scoring.score(grade).composite == 0.0
  end

  test "pass rate is scaled by quality" do
    grade = %Checks{
      compile_ok: true,
      visible_ok: true,
      hidden_ok: true,
      hidden_passed: 1,
      hidden_total: 2
    }

    scored =
      Scoring.score(grade, %{format_ok: false, out_of_scope: 1, diff_lines: 10, credo_delta: 0})

    assert scored.pass_rate == 0.5
    assert scored.composite == 0.425
  end

  test "pass@k is one when any attempt is perfect" do
    assert Scoring.pass_at([0.0, 1.0]) == 1.0
    assert Scoring.pass_at([0.5, 0.5]) == 0.0
  end

  test "out of scope files" do
    assert Checks.out_of_scope(["lib/a.ex", "mix.exs"], ["lib"]) == ["mix.exs"]
  end
end
