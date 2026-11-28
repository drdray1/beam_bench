defmodule PantryWeb.UserAuth do
  @moduledoc """
  Session plugs and LiveView `on_mount` hooks for `current_scope`.
  """

  use PantryWeb, :verified_routes

  import Phoenix.LiveView
  import Plug.Conn

  alias Pantry.Accounts
  alias Pantry.Accounts.Scope

  @doc """
  Assigns `:current_scope` from the session token.
  """
  def fetch_current_scope(conn, _opts) do
    scope =
      conn
      |> get_session(:user_token)
      |> Accounts.get_user_by_session_token()
      |> Scope.for_user()

    Plug.Conn.assign(conn, :current_scope, scope)
  end

  @doc """
  `on_mount` hooks for the current scope.

  * `:mount_current_scope` assigns the scope and continues.
  * `:require_authenticated` redirects to log in when no user is present.
  """
  def on_mount(_hook, _params, _session, _socket)

  def on_mount(:mount_current_scope, _params, session, socket) do
    {:cont, mount_scope(socket, session)}
  end

  def on_mount(:require_authenticated, _params, session, socket) do
    socket = mount_scope(socket, session)

    if socket.assigns.current_scope && socket.assigns.current_scope.user do
      {:cont, socket}
    else
      socket =
        socket
        |> put_flash(:error, "You must log in to access this page.")
        |> redirect(to: ~p"/users/log-in")

      {:halt, socket}
    end
  end

  @doc """
  Logs the user out and redirects home.
  """
  def log_out_user(conn) do
    if token = get_session(conn, :user_token) do
      Accounts.delete_user_session_token(token)
    end

    conn
    |> configure_session(drop: true)
    |> redirect(to: ~p"/")
  end

  defp mount_scope(socket, session) do
    scope =
      session
      |> Map.get("user_token")
      |> Accounts.get_user_by_session_token()
      |> Scope.for_user()

    Phoenix.Component.assign(socket, :current_scope, scope)
  end
end
