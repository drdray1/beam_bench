Add `POST /api/webhooks/broker`. Read the raw body. Require headers
        `x-timestamp` (unix seconds) and `x-signature` (lowercase hex HMAC-SHA256
        of `timestamp <> "." <> body` using `:webhook_secret` from config).
        Reject timestamps more than 300 seconds from now and bad signatures
        with 401. A valid request returns 200 JSON `%{ok: true}`.
