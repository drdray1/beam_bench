defmodule Pantry.AccountsTest do
  use Pantry.DataCase, async: true

  alias Pantry.Accounts

  test "registers and authenticates a user" do
    assert {:ok, user} =
             Accounts.register_user(%{email: "ada@pantry.test", password: "password123"})

    assert user.role == "cook"
    assert {:ok, found} = Accounts.authenticate("ada@pantry.test", "password123")
    assert found.id == user.id
    assert {:error, :invalid} = Accounts.authenticate("ada@pantry.test", "nope")
  end

  test "session token round trip" do
    user = Pantry.AccountsFixtures.user_fixture()
    token = Accounts.generate_user_session_token(user)
    assert Accounts.get_user_by_session_token(token).id == user.id
    assert :ok = Accounts.delete_user_session_token(token)
    assert Accounts.get_user_by_session_token(token) == nil
  end
end
