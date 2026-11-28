defmodule PantryWeb.Hidden.UploadTest do
  use PantryWeb.ConnCase, async: true

  setup :register_and_log_in_user

  test "a png is consumed onto the recipe", %{conn: conn, user: user} do
    {:ok, view, html} = live(conn, ~p"/recipes/new")
    assert html =~ ".png"

    photo = <<137, 80, 78, 71, 13, 10, 26, 10, 0>>
    upload =
      file_input(view, "#recipe-form", :photo, [
        %{name: "chili.png", content: photo, type: "image/png"}
      ])

    render_upload(upload, "chili.png")

    view
    |> form("#recipe-form", recipe: %{title: "Chili", servings: 4, description: "Hot"})
    |> render_submit()

    [recipe] = Pantry.Recipes.list_recipes(Pantry.Accounts.Scope.for_user(user))
    assert recipe.photo_path =~ "chili.png"
  end
end
