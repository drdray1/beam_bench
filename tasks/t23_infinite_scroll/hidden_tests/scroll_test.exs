defmodule RoomsWeb.Hidden.ScrollTest do
  use RoomsWeb.ConnCase, async: true

  setup :register_and_log_in_user

  test "the first page hides later messages until load-more", %{conn: conn, user: user} do
    scope = Rooms.Accounts.Scope.for_user(user)
    {:ok, room} = Rooms.Chat.create_room(scope, %{name: "Kitchen"})

    for n <- 1..25 do
      {:ok, _} = Rooms.Chat.send_message(scope, room, %{body: "message-#{n}"})
    end

    {:ok, view, html} = live(conn, ~p"/rooms/#{room.id}")
    assert has_element?(view, "#messages[phx-viewport-bottom=load-more]")
    assert html =~ "message-1"
    refute html =~ "message-25"
    html = render_hook(view, "load-more", %{})
    assert html =~ "message-25"
  end
end
