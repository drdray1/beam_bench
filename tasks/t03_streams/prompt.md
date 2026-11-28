The recipe index renders `@recipes` as a normal assign. Convert it to
        `stream/3`. The container id stays `recipes` and must set
        `phx-update="stream"`. Deleting a recipe should `stream_delete` that row.
        Keep the DOM id `recipes-<id>` so existing controls still work.
