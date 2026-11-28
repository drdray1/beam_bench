defmodule Rooms.Hidden.RaceTest do
  use Rooms.DataCase, async: true

  test "the broadcast is in the mailbox when send_message returns" do
    user = Rooms.AccountsFixtures.user_fixture()
    scope = Rooms.Accounts.Scope.for_user(user)
    {:ok, room} = Rooms.Chat.create_room(scope, %{name: "Kitchen"})
    Phoenix.PubSub.subscribe(Rooms.PubSub, Rooms.Chat.topic(room))
    {:ok, message} = Rooms.Chat.send_message(scope, room, %{body: "hi"})
    assert_received {:new_message, %{id: id, body: "hi"}}
    assert id == message.id
  end
end
