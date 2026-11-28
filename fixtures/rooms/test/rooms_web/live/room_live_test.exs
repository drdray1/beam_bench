defmodule RoomsWeb.RoomLiveTest do
  use RoomsWeb.ConnCase, async: true

  setup :register_and_log_in_user

  test "creates a room and sends a message", %{conn: conn, user: user} do
    {:ok, view, _html} = live(conn, ~p"/rooms")

    {:ok, view, html} =
      view
      |> form("#room-form", room: %{name: "Kitchen", topic: "Dinner"})
      |> render_submit()
      |> follow_redirect(conn)

    assert html =~ "Kitchen"

    view |> form("#message-form", message: %{body: "Soup is on"}) |> render_submit()
    assert render(view) =~ "Soup is on"
    assert render(view) =~ user.email
  end
end
