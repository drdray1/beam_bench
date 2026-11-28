defmodule RoomsWeb.UserRegistrationController do
  use RoomsWeb, :controller

  alias Rooms.Accounts
  alias Rooms.Accounts.User

  def new(conn, _params) do
    render(conn, :new, changeset: User.registration_changeset(%User{}, %{}))
  end

  def create(conn, %{"user" => params}) do
    case Accounts.register_user(params) do
      {:ok, user} ->
        token = Accounts.generate_user_session_token(user)

        conn
        |> configure_session(renew: true)
        |> clear_session()
        |> put_session(:user_token, token)
        |> put_flash(:info, "Account created")
        |> redirect(to: ~p"/rooms")

      {:error, changeset} ->
        render(conn, :new, changeset: changeset)
    end
  end
end
