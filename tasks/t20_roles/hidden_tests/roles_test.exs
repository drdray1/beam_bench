defmodule PantryWeb.Hidden.RolesTest do
  use PantryWeb.ConnCase, async: true

  test "cooks are redirected and admins are not" do
    cook = Pantry.AccountsFixtures.user_fixture()
    admin = Pantry.AccountsFixtures.user_fixture(%{role: "admin"})

    cook_conn = build_conn() |> log_in_user(cook)
    assert {:error, {:redirect, %{to: "/recipes"}}} = live(cook_conn, ~p"/admin/recipes")

    admin_conn = build_conn() |> log_in_user(admin)
    {:ok, _view, html} = live(admin_conn, ~p"/admin/recipes")
    assert html =~ "Moderation"
  end
end
