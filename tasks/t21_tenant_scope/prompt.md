`Recipes.get_recipe!/2` must take a scope and raise `Ecto.NoResultsError`
        when the recipe belongs to someone else. The show page redirects to
        `/recipes` in that case. Update LiveView callers to pass
        `socket.assigns.current_scope`.
