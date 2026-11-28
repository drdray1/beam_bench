`/admin/recipes` is open to every signed-in user. Put it in its own
        `live_session` whose `on_mount` allows only `role == "admin"`. Cooks
        are redirected to `/recipes` with the flash "Admins only". Admins see
        the Moderation heading.
