defmodule Pantry.Hidden.ObanTest do
  use Pantry.DataCase, async: false
  use Oban.Testing, repo: Pantry.Repo

  test "publish worker options, enqueue, and cron" do
    opts = Pantry.Workers.PublishRecipe.__opts__()
    assert opts[:max_attempts] == 5
    assert opts[:unique][:period] == 60

    user = Pantry.AccountsFixtures.user_fixture()
    recipe = Pantry.RecipesFixtures.recipe_fixture(user)

    {:ok, _job} =
      Pantry.Workers.PublishRecipe.new(%{recipe_id: recipe.id}) |> Oban.insert()

    assert_enqueued(worker: Pantry.Workers.PublishRecipe, args: %{recipe_id: recipe.id})
    assert {"0 * * * *", Pantry.Workers.ExpireDraftsWorker} in Pantry.ObanConfig.crontab()
  end
end
