# Deploy Désir Voyage to o2switch

[Deploy production](https://github.com/OctoberLaurent/desirvoyage/actions/workflows/deploy.yml) tests pull requests to `master`. A push to `master` runs the same checks and automatically publishes the tested commit to [Désir Voyage](https://desir-voyage.lepl.at/). To redeploy, select **Run workflow** and choose `master`.

## One-time setup

Limit the [production environment](https://github.com/OctoberLaurent/desirvoyage/settings/environments) to the `master` branch. Add these environment secrets using the same names as CV Style.

| Secret | Value |
| --- | --- |
| `CPANEL_SERVER` | Full o2switch server hostname for HTTPS on port 2083 and SSH on port 22, without a scheme or port |
| `CPANEL_USERNAME` | cPanel account that owns the site |
| `CPANEL_API_TOKEN` | cPanel API token permitted to manage the SSH whitelist |
| `SSH_PRIVATE_KEY` | Dedicated private key for unattended SSH with its public key authorized in cPanel |
| `SSH_KNOWN_HOSTS` | OpenSSH known_hosts entry for the exact server hostname, verified with the hosting provider |

Use the original credentials or issue new ones. GitHub does not expose saved secret values. Never commit credentials or paste them in logs.

The server needs PHP 8.4, Composer 2, rsync and an existing checkout at `$HOME/desir-voyage.lepl.at` on `master` with non-interactive Git read access to origin. The tracked .env file contains defaults and follows Git updates. Keep production credentials and the web runtime settings in .env.local or server environment variables. Confirm that the web process runs with `APP_ENV=prod` and `APP_DEBUG=0`. The deployment exports these values only for CLI commands.

## Publication

1. GitHub builds versioned assets with Node.js 22 and frozen Yarn dependencies. It runs migrations, fixtures, container lint and PHPUnit on a disposable MariaDB service. Pull requests stop here.
2. A separate production job downloads the build and temporarily allows its IPv4 address through the o2switch SSH firewall.
3. It stages the build outside the web root and checks the server branch, tracked files and upstream commit. It aborts if the tested commit is stale or a change affects protected server files.
4. It fast-forwards the existing checkout, installs PHP production dependencies, installs bundle assets, publishes the compiled files and clears the Symfony cache. Old hashed assets remain available for cached pages.
5. The cleanup step removes temporary firewall rules even after a failed transfer. The final check requests the HTTPS homepage.

Production migrations remain manual. Review schema changes, take a database backup and coordinate any required migration before merging. Never run the test fixture commands on production.

## Recovery

This is an in-place update. A failure after the fast-forward can leave a partial release. Check the failed step, correct the cause and rerun the latest master workflow. If a runner is lost, check the SSH whitelist in cPanel for a leftover rule. To roll back application changes, revert the faulty commit through a pull request. Review database compatibility separately. Preserve local environment files, both .htaccess files and public/data.
