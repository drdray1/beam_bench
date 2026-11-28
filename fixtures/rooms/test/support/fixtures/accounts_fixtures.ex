defmodule Rooms.AccountsFixtures do
  @moduledoc """
  Test helpers for accounts.
  """

  alias Rooms.Accounts

  def unique_email, do: "user#{System.unique_integer([:positive])}@rooms.test"

  def user_fixture(attrs \\ %{}) do
    attrs =
      Enum.into(attrs, %{
        email: unique_email(),
        password: "password123"
      })

    {:ok, user} = Accounts.register_user(attrs)
    user
  end
end
