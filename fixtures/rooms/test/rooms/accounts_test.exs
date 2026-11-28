defmodule Rooms.AccountsTest do
  use Rooms.DataCase, async: true

  alias Rooms.Accounts

  test "registers and authenticates a user" do
    assert {:ok, user} =
             Accounts.register_user(%{email: "ada@rooms.test", password: "password123"})

    assert user.role == "cook"
    assert {:ok, found} = Accounts.authenticate("ada@rooms.test", "password123")
    assert found.id == user.id
    assert {:error, :invalid} = Accounts.authenticate("ada@rooms.test", "nope")
  end

  test "session token round trip" do
    user = Rooms.AccountsFixtures.user_fixture()
    token = Accounts.generate_user_session_token(user)
    assert Accounts.get_user_by_session_token(token).id == user.id
    assert :ok = Accounts.delete_user_session_token(token)
    assert Accounts.get_user_by_session_token(token) == nil
  end
end
