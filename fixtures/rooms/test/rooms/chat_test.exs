defmodule Rooms.ChatTest do
  use Rooms.DataCase, async: true

  alias Rooms.Accounts.Scope
  alias Rooms.Chat

  test "creates a room and stores a message" do
    user = Rooms.AccountsFixtures.user_fixture()
    scope = Scope.for_user(user)
    assert {:ok, room} = Chat.create_room(scope, %{name: "Kitchen", topic: "Dinner"})
    assert {:ok, message} = Chat.send_message(scope, room, %{body: "Hello"})
    assert Enum.map(Chat.list_messages(room), & &1.id) == [message.id]
    assert Chat.topic(room) == "room:#{room.id}"
  end
end
