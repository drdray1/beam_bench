defmodule RoomsWeb.Hidden.PubSubTest do
  use RoomsWeb.ConnCase, async: true

  test "another view receives the message" do
    author = Rooms.AccountsFixtures.user_fixture()
    reader = Rooms.AccountsFixtures.user_fixture()
    scope = Rooms.Accounts.Scope.for_user(author)
    {:ok, room} = Rooms.Chat.create_room(scope, %{name: "Kitchen"})

    conn1 = build_conn() |> log_in_user(author)
    conn2 = build_conn() |> log_in_user(reader)
    {:ok, view1, _} = live(conn1, ~p"/rooms/#{room.id}")
    {:ok, view2, _} = live(conn2, ~p"/rooms/#{room.id}")

    view1 |> form("#message-form", message: %{body: "Soup is on"}) |> render_submit()
    assert render(view2) =~ "Soup is on"
  end
end
