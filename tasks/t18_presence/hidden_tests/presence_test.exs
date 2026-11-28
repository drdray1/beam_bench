defmodule RoomsWeb.Hidden.PresenceTest do
  use RoomsWeb.ConnCase, async: false

  test "both members are listed" do
    owner = Rooms.AccountsFixtures.user_fixture()
    guest = Rooms.AccountsFixtures.user_fixture()
    {:ok, room} = Rooms.Chat.create_room(Rooms.Accounts.Scope.for_user(owner), %{name: "Kitchen"})
    {:ok, _view1, _} = live(build_conn() |> log_in_user(owner), ~p"/rooms/#{room.id}")
    {:ok, view2, _} = live(build_conn() |> log_in_user(guest), ~p"/rooms/#{room.id}")
    html = render(view2)
    assert html =~ owner.email
    assert html =~ guest.email
  end
end
