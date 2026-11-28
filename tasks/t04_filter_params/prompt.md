Add a filter box to the recipe index. `handle_params/3` reads `q` and
        shows only titles that contain it, case-insensitive. Changing the box
        patches `/recipes?q=...` so a refresh keeps the filter.
