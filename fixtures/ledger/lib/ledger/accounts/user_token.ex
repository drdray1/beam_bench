defmodule Ledger.Accounts.UserToken do
  @moduledoc """
  Session tokens stored hashed-by-value (raw random bytes) for a user.
  """

  use Ecto.Schema

  schema "users_tokens" do
    field :token, :binary
    field :context, :string
    belongs_to :user, Ledger.Accounts.User

    timestamps(type: :utc_datetime, updated_at: false)
  end
end
