defmodule Ledger.AccountsTest do
  use Ledger.DataCase, async: true

  alias Ledger.Accounts

  test "registers and authenticates a user" do
    assert {:ok, user} =
             Accounts.register_user(%{email: "ada@ledger.test", password: "password123"})

    assert user.role == "cook"
    assert {:ok, found} = Accounts.authenticate("ada@ledger.test", "password123")
    assert found.id == user.id
    assert {:error, :invalid} = Accounts.authenticate("ada@ledger.test", "nope")
  end

  test "session token round trip" do
    user = Ledger.AccountsFixtures.user_fixture()
    token = Accounts.generate_user_session_token(user)
    assert Accounts.get_user_by_session_token(token).id == user.id
    assert :ok = Accounts.delete_user_session_token(token)
    assert Accounts.get_user_by_session_token(token) == nil
  end
end
