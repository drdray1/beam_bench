The recipe index crashes for a signed-in cook. Phoenix 1.8 stores the
        user on `current_scope`, not `@current_user`. The subtitle should show
        the signed-in email from `@current_scope.user.email`.
