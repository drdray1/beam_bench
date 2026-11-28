defmodule RoomsWeb.Hidden.RateLimitTest do
  use RoomsWeb.ConnCase, async: true

  setup :register_and_log_in_user

  test "the sixth send is rejected", %{conn: conn, user: user} do
    scope = Rooms.Accounts.Scope.for_user(user)
    {:ok, room} = Rooms.Chat.create_room(scope, %{name: "Kitchen"})
    {:ok, view, _} = live(conn, ~p"/rooms/#{room.id}")

    for n <- 1..5 do
      view |> form("#message-form", message: %{body: "m#{n}"}) |> render_submit()
    end

    html = view |> form("#message-form", message: %{body: "too many"}) |> render_submit()
    assert html =~ "Slow down"
    refute html =~ "too many"
  end
end
