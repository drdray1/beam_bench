Add `Pantry.Workers.PublishRecipe` on the default queue with `max_attempts: 5`
        and `unique: [period: 60]`. `perform/1` sets that recipe's visibility to
        "public". Register `Pantry.Workers.ExpireDraftsWorker` on
        `Pantry.ObanConfig.crontab/0` at `0 * * * *`.
