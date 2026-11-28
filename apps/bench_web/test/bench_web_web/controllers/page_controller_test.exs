defmodule BenchWeb.LeaderboardLiveTest do
  use BenchWeb.ConnCase

  test "root layout sets the viewport", %{conn: conn} do
    conn = get(conn, ~p"/")
    html = html_response(conn, 200)

    assert html =~ ~s(name="viewport")
    assert html =~ ~s(content="width=device-width, initial-scale=1")
  end

  test "mobile nav toggle is on every page", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/")
    assert has_element?(view, "#mobile-nav-toggle")
    assert has_element?(view, "#mobile-nav-panel")
  end

  test "copy prompt is on the home page and follows the pickers", %{conn: conn} do
    {:ok, view, html} = live(conn, ~p"/")
    assert html =~ "Copy agent prompt"
    assert has_element?(view, "#copy-prompt-copy")
    assert html =~ "mix bench.verify"

    view
    |> form("#copy-prompt-form", %{
      "harness" => "claude_code",
      "model" => "anthropic/claude-sonnet",
      "mode" => "local",
      "task_choice" => "t01_add_cuisine"
    })
    |> render_change()

    html = render(view)
    assert html =~ "--harness claude_code"
    assert html =~ "--model anthropic/claude-sonnet"
    assert html =~ "--tasks t01_add_cuisine"

    view |> element("#copy-prompt-copy") |> render_click()
    assert render(view) =~ "Copied!"
  end

  test "renders seeded scores", %{conn: conn} do
    BenchCore.Seed.insert!()
    {:ok, _view, html} = live(conn, ~p"/")
    assert html =~ "claude-opus"
    assert html =~ "rtx-3070-8gb"

    {:ok, _view, html} = live(conn, ~p"/tasks")
    assert html =~ "t01_add_cuisine"

    {:ok, _view, html} = live(conn, ~p"/runs")
    assert html =~ "claude-opus"

    {:ok, _view, html} = live(conn, ~p"/hardware")
    assert html =~ "rtx-3070-8gb"

    {:ok, _view, html} = live(conn, ~p"/workers")
    assert html =~ "No workers have registered."
  end
end
