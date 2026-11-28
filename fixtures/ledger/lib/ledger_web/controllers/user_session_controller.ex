defmodule LedgerWeb.UserSessionController do
  use LedgerWeb, :controller

  alias Ledger.Accounts

  def new(conn, _params) do
    render(conn, :new)
  end

  def create(conn, %{"user" => %{"email" => email, "password" => password}}) do
    case Accounts.authenticate(email, password) do
      {:ok, user} -> log_in(conn, user)
      {:error, :invalid} -> invalid(conn)
    end
  end

  def create(conn, _params), do: invalid(conn)

  def delete(conn, _params) do
    LedgerWeb.UserAuth.log_out_user(conn)
  end

  defp log_in(conn, user) do
    token = Accounts.generate_user_session_token(user)

    conn
    |> configure_session(renew: true)
    |> clear_session()
    |> put_session(:user_token, token)
    |> put_flash(:info, "Welcome back")
    |> redirect(to: ~p"/watchlist")
  end

  defp invalid(conn) do
    conn
    |> put_flash(:error, "Invalid email or password")
    |> redirect(to: ~p"/users/log-in")
  end
end
