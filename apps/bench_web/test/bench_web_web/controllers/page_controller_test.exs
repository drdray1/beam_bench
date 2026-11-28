defmodule BenchWeb.LeaderboardLiveTest do
  use BenchWeb.ConnCase

  test "renders seeded scores", %{conn: conn} do
    BenchCore.Seed.insert!()
    {:ok, _view, html} = live(conn, ~p"/")
    assert html =~ "claude-opus"
    assert html =~ "rtx-3070-8gb"

    {:ok, _view, html} = live(conn, ~p"/tasks")
    assert html =~ "t01_add_cuisine"
  end
end
