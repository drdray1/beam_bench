defmodule LedgerWeb.ResearchLiveTest do
  use LedgerWeb.ConnCase, async: true

  setup :register_and_log_in_user

  test "appends streamed tokens", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/research")
    view |> element("#run-research") |> render_click()
    html = await_brief(view)
    assert html =~ "alpha"
    assert html =~ "beta"
    assert html =~ "gamma"
  end

  defp await_brief(view, attempts \\ 25) do
    html = render(view)

    cond do
      html =~ "gamma" ->
        html

      attempts <= 0 ->
        html

      true ->
        Process.sleep(20)
        await_brief(view, attempts - 1)
    end
  end
end
