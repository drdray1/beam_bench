defmodule Pantry.Accounts.User do
  @moduledoc """
  A pantry account. `role` is `"cook"` or `"admin"`.
  """

  use Ecto.Schema
  import Ecto.Changeset

  alias Pantry.Accounts.Password

  @type t :: %__MODULE__{}

  schema "users" do
    field :email, :string
    field :password, :string, virtual: true, redact: true
    field :hashed_password, :string, redact: true
    field :role, :string, default: "cook"

    timestamps(type: :utc_datetime)
  end

  @doc """
  Registration changeset. Hashes the password and never persists the plaintext.
  """
  def registration_changeset(user, attrs) do
    user
    |> cast(attrs, [:email, :password, :role])
    |> validate_required([:email, :password])
    |> validate_format(:email, ~r/^[^\s]+@[^\s]+$/, message: "must be an email")
    |> validate_length(:password, min: 8, max: 72)
    |> validate_inclusion(:role, ~w(cook admin))
    |> unique_constraint(:email)
    |> put_password_hash()
  end

  defp put_password_hash(changeset) do
    if password = get_change(changeset, :password) do
      put_change(changeset, :hashed_password, Password.hash(password))
    else
      changeset
    end
  end
end
