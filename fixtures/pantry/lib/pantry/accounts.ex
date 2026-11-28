defmodule Pantry.Accounts do
  @moduledoc """
  Accounts context: registration, passwords, and session tokens.
  """

  import Ecto.Query

  alias Pantry.Accounts.Password
  alias Pantry.Accounts.User
  alias Pantry.Accounts.UserToken
  alias Pantry.Repo

  @doc """
  Registers a user from `%{email, password}` and an optional `role`.
  """
  @spec register_user(map()) :: {:ok, User.t()} | {:error, Ecto.Changeset.t()}
  def register_user(attrs) do
    %User{}
    |> User.registration_changeset(attrs)
    |> Repo.insert()
  end

  @doc """
  Returns the user when the email and password match.
  """
  @spec authenticate(String.t(), String.t()) :: {:ok, User.t()} | {:error, :invalid}
  def authenticate(email, password) when is_binary(email) and is_binary(password) do
    user = Repo.get_by(User, email: email)

    cond do
      user && Password.verify(password, user.hashed_password) -> {:ok, user}
      true -> {:error, :invalid}
    end
  end

  @doc """
  Builds a session token and stores it. The raw token goes in the session.
  """
  @spec generate_user_session_token(User.t()) :: binary()
  def generate_user_session_token(%User{} = user) do
    token = :crypto.strong_rand_bytes(32)

    Repo.insert!(%UserToken{
      token: token,
      context: "session",
      user_id: user.id
    })

    token
  end

  @doc """
  Looks up the user for a session token, or `nil`.
  """
  @spec get_user_by_session_token(binary() | nil) :: User.t() | nil
  def get_user_by_session_token(token) when is_binary(token) do
    Repo.one(
      from t in UserToken,
        where: t.token == ^token and t.context == "session",
        join: u in assoc(t, :user),
        select: u
    )
  end

  def get_user_by_session_token(_), do: nil

  @doc """
  Deletes one session token.
  """
  @spec delete_user_session_token(binary()) :: :ok
  def delete_user_session_token(token) when is_binary(token) do
    Repo.delete_all(from t in UserToken, where: t.token == ^token)
    :ok
  end
end
