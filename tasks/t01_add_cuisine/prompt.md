Add a required `cuisine` string to recipes. That means the Ecto schema,
        the changeset (blank cuisine is invalid), a migration, the recipe form,
        and the recipe show page. Existing recipes can have a null cuisine until
        they are edited; new recipes must send one.
