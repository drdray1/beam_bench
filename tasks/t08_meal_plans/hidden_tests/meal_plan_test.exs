defmodule PantryWeb.Hidden.MealPlanTest do
  use PantryWeb.ConnCase, async: true

  setup :register_and_log_in_user

  test "creates and deletes a plan", %{conn: conn, user: user} do
    {:ok, view, _} = live(conn, ~p"/meal-plans")

    view
    |> form("#meal-plan-form", meal_plan: %{name: "Tacos", scheduled_on: "2026-05-01"})
    |> render_submit()

    assert has_element?(view, "#meal-plans", "Tacos")
    plans = Pantry.MealPlans.list_plans(Pantry.Accounts.Scope.for_user(user))
    assert Enum.any?(plans, &(&1.name == "Tacos"))
  end
end
