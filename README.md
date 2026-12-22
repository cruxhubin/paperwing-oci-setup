# Paperwing setup for Oracle Cloud

This package lets Paperwing send email through your own Oracle Cloud account. You start it from the **Connect Oracle
Cloud** page in Paperwing, and approve it on Oracle's own site. These are the exact files Oracle runs.

## What it adds to your account

- Your sending domain, with a DKIM key, and one approved From address.
- A user that can only send email.
- A user that can only read this setup's own delivery logs and your account's list of blocked addresses.
- A log of accepted and relayed email, kept for 30 days.
- A group for each user and one policy that gives them those permissions.

It does not change anything that is already in the account, and Paperwing never gets your Oracle sign-in.

## The connection code

When the job finishes, the stack's **Application information** tab shows a connection code to paste into Paperwing. It
holds the sending password and the read-only key, so treat it like a password: do not email or share it. The same values
are in the stack's Terraform state, which administrators of your account can read.

## Undo it

Open the stack in Oracle Cloud and run **Destroy**. That removes everything listed above.

## License

AGPL-3.0-only. See [LICENSE](LICENSE).
