defmodule Ledger.Accounts.Scope do
  @moduledoc """
  The current authentication scope, matching Phoenix 1.8 `phx.gen.auth`.

  LiveViews and contexts receive a `%Scope{}` instead of a bare user.
  """

  alias Ledger.Accounts.User

  defstruct [:user]

  @type t :: %__MODULE__{user: User.t() | nil}

  @spec for_user(User.t() | nil) :: t() | nil
  def for_user(%User{} = user), do: %__MODULE__{user: user}
  def for_user(nil), do: nil
end
