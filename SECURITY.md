# Security policy

## Reporting a vulnerability

Do not include secrets, credentials, private repository names, database URLs, or AI chat content in a public issue.

For security-sensitive findings, use GitHub's private vulnerability reporting feature if it is enabled for the repository. Otherwise, contact the repository owner through a private channel listed on their GitHub profile.

## Script boundaries

The repair scripts intentionally avoid:

- reading DataGrip database credentials;
- reading Codex authentication files;
- collecting AI chat transcripts;
- deleting user-level npm project files;
- making network requests outside npm package installation;
- changing database or project configuration.

Review all scripts before running them in enterprise environments.
