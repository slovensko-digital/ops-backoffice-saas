# Odkaz pre starostu - BackOffice - SaaS

## Local development

### Next to the local portal

Run one Backoffice per PRO responsible subject of the local portal, e.g. Malacky and Trnava, to click through a hand-off from one Backoffice to the other. The portal's `bin/ops up` starts them next to Triage, `bin/ops reset` wipes them, and `bin/activate-seeded-municipalities` activates them as PRO, see "Run the stack locally" in the [ops-portal README](https://github.com/slovensko-digital/ops-portal#run-the-stack-locally). They use `dev/up` and `dev/compose` from here, with the portal ids in the portal's `config/local_backoffices.yml`:

```
dev/up malacky 1 Malacky 22 1 <api token> <webhook secret>
```

`dev/up <instance> <slot> ...` writes the values to `.env.<instance>` and starts the docker compose project `ops-backoffice-<instance>` with its own containers and volumes:

| Slot | Backoffice | Mailpit |
|---|---|---|
| 1 | http://malacky.localhost:8081 | http://localhost:8026 |
| 2 | http://trnava.localhost:8082 | http://localhost:8027 |

- Login `admin@example.org` / `PASSword123`, like the local Triage. Each Backoffice has a host name of its own: cookies ignore ports, so Backoffices (and Triage on `localhost:8080`) on the same host name log each other out. Chrome and Firefox resolve `*.localhost` without any setup.
- The first start runs `zammad-init` and takes a few minutes.
- No OPS sample tickets, only Zammad's welcome ticket and the portal's tickets. `dev/setup.rb` gives the admin the Incoming group and the role "Správca podnetov pre OPS" on every start, which the sample tickets did.
- The Backoffice calls the portal on the host at `http://host.docker.internal:3000`.
- Its database is `ops_backoffice_<instance>_development` in the portal's Postgres, next to the portal's and Triage's (`postgresql://ops:ops@localhost:5432/ops_backoffice_malacky_development`). `dev/compose` loads `docker-compose.ops-postgres.yml`, which leaves out `zammad-postgresql`, so start the portal's Postgres first (`bin/ops up` does). `zammad-init` creates the database on the first start.

| Command | When |
|---|---|
| `dev/up <instance> <slot> ...` | the first start, and whenever the portal's values change (e.g. after a portal reset). Writes `.env.<instance>`, then runs `dev/compose <instance> up -d --build --force-recreate` |
| `dev/compose <instance> up -d` | every day |
| `dev/compose <instance> logs -f zammad-railsserver` | any other docker compose command, `dev/compose` adds the project `ops-backoffice-<instance>`, `--env-file .env.<instance>` and `docker-compose.ops-postgres.yml` |
| `dev/compose <instance> down -v`, then drop its database | to wipe it, e.g. `psql postgresql://ops:ops@localhost:5432/postgres -c 'DROP DATABASE ops_backoffice_malacky_development WITH (FORCE)'` |

**In an environment of the portal's `bin/worktree`** ("Work on several branches at once" in the [ops-portal README](https://github.com/slovensko-digital/ops-portal#work-on-several-branches-at-once)) the instance has the environment's name in it, e.g. `malacky-admin-home` for the environment `admin-home`: `bin/ops` runs `dev/up malacky-admin-home 1 ...`, so it gets `.env.malacky-admin-home`, the project `ops-backoffice-malacky-admin-home`, the database `ops_backoffice_malacky_admin_home_development` and http://malacky-admin-home.localhost:8081, on the same ports as `malacky`. One environment runs at a time, `bin/ops up` stops the others' Backoffices. `bin/worktree rm` removes its containers, volumes, images, database and `.env.<instance>`. To change the Backoffice together with the portal, `bin/worktree new <branch> --backoffice`, or `bin/worktree add backoffice` later, makes a worktree of this repo on the portal's branch, then `bin/ops up --build` there.

**Wipe it together with the portal.** `down -v` removes its volumes, but its database (and with it the tickets) stays in the portal's Postgres until you drop it. After a portal reset the issue ids start at 300300 again. Creating `OPS-300300` in a Backoffice that still has it fails with "Please contact your administrator" (a duplicate ticket number in its log), and the Connector job in the portal's GoodJob keeps failing. The portal's `bin/ops reset` wipes the portal, Triage and every Backoffice together, then run `bin/activate-seeded-municipalities` there. Wipe a Backoffice alone, without the portal, only together with the portal's cache of its users, or the Connector sends user ids the new Backoffice doesn't have (`Invalid value for param 'customer_id'`), e.g. for Malacky:

```
cd ../ops-portal && bin/rails runner 'Connector::Tenant.find_by!(name: "Malacky").users.destroy_all'
```

### On its own

```
docker compose up -d --build
```

Backoffice on http://127.0.0.1:8081 and Mailpit on http://localhost:8026, the same ports as slot 1. It has its own `zammad-postgresql`, not the portal's Postgres. Settings come from `.env.sample`, put local overrides into `.env`. After changing `.env`, run `docker compose up -d --force-recreate`, the init sets the webhooks again with the new values.

### Both ways

- Mailpit: every email the Backoffice sends lands here, never in a real inbox (`dev/mail_catcher.rb`, mounted by `docker-compose.yml` only).
- `zammad-dev-setup` gives the portal's tech account all groups right away (`dev/setup.rb`), so subtasks work without waiting for the 15-minute scheduler.
- To apply code changes, run `docker compose up -d --build` (or `dev/compose <instance> up -d --build`) again.
- Each Zammad needs about 1.5 GB of Docker Desktop memory, Triage and two Backoffices about 4.5 GB (Settings → Resources). When memory runs out, Zammad containers exit with code 137.


## Available kamal aliases

```
kamal console -d dev_staremesto_ba          # rails console in primary web container
kamal shell -d dev_staremesto_ba            # bash in primary web container
kamal logs -d dev_staremesto_ba             # logs of primary web container
kamal reindex_elastic -d dev_staremesto_ba  # reindex to elasticsearch
```

## Run command in all destinations

```
./exec_all.sh -d dev -c maintenance_on
```

```
./exec_all.sh -d dev --shell -c "date"
```

See `./exec_all.sh --help`


## Deploy action

Deploy with the `Deploy to DEV` or `Deploy to PROD` action: `Actions` -> `(left menu)` -> `Deploy to DEV` / `Deploy to PROD` -> `Run workflow`, pick a town or `all` -> `Run workflow`.

`Deploy to PROD` runs only from the `main` branch. `Deploy to DEV` can be run from any branch.

Both build the images of the chosen towns once, in one job (`build.yml`), then deploy the towns, at most 3 at a time, with `kamal deploy -P`. `all` means every `config/deploy.<stage>_*.yml`. Each town keeps its own image (`sd/ops-backoffice-<town>`), because Kamal requires the image's `service` label to match the destination; only the label differs between them.

A deploy boots the Redis accessory only when its container does not exist yet, so a running Redis is not restarted. After changing the accessory's config (e.g. its image), run `kamal accessory reboot redis -d <destination>` yourself.


## New deployment

We are using Kamal for deployment. Each deployment needs its own `destination`. File `config/deploy.<destination>.yml` must be created - take other existing configs as example. To make deploy possible from github action, add the destination to the options in `dev_deploy.yml` or `prod_deploy.yml`; `all` picks up the new config on its own, and the deploy reads the URL from its `proxy.host`.

### GitHub Environment secrets and variables

For each destination create GitHub Environment and setup secrets and variables in it.

Variables:

```
ADMIN_EMAIL                     # email address of the first admin user created at initialization
MONITORING_TOKEN                # secret token that is used to call zammad's healthcheck
```

Optional variables:

```
NOTIFICATION_SMTP_HOST          # SMTP server for notification email, defaults to smtp.m1.websupport.sk
NOTIFICATION_SMTP_PORT          # defaults to 587
```

Secrets:

```
RAILS_MASTER_KEY                # generate random
POSTGRES_PASSWORD               # generate random and set in postgres, see below
ZAMMAD_ELASTICSEARCH_PASSWORD   # generate random and set in triage elastic, see below
API_TOKEN                       # generate random and set in Connector::Tenant in OPS portal app
WEBHOOK_SECRET                  # generate random and set in Connector::Tenant in OPS portal app
ADMIN_PASSWORD
```

Optional secrets:

```
NOTIFICATION_SMTP_USER          # SMTP login for notification email, defaults to NOTIFICATION_SENDER_EMAIL from the deploy config
NOTIFICATION_SMTP_PASSWORD      # Password for notification email
S3_URL                          # Database storage will be used if not provided
GOOGLE_OAUTH2_CLIENT_ID         #
GOOGLE_OAUTH2_CLIENT_SECRET     # redirect URI: /auth/google_oauth2/callback
```

Destination `staremesto_ba` is used in the rest of the readme.

Note: *Some vaule in the config must be named with underscores, some with dashes.*

### PostgreSQL

Setup Postgres user and database on server:
```
CREATE USER ops_backoffice_staremesto_ba WITH PASSWORD '...';
CREATE DATABASE ops_backoffice_staremesto_ba_staging WITH OWNER ops_backoffice_staremesto_ba;
```

Add entry to `pg_hba.conf`:
```
host    ops_backoffice_staremesto_ba_staging ops_backoffice_staremesto_ba 172.17.0.0/16 scram-sha-256
host    ops_backoffice_staremesto_ba_staging ops_backoffice_staremesto_ba 172.18.0.0/16 scram-sha-256
```

Reload pg conf:
```
SELECT pg_reload_conf();
```

### Elasticsearch

Elasticsearch instance is running as `kamal accessory` in [`ops-triage-zammad`](https://github.com/slovensko-digital/ops-triage-zammad) deployment. To setup elasticsearch user and role for backoffice, use helper in the triage repository:

```
kamal elastic_add_backoffice -d dev_staremesto_ba
user: staremesto_ba         # you will be prompted to enter username
password:                   # you will be prompted to enter - hidden
Done!
```

### Portal Connector::Tenant

See [ops repository](https://github.com/slovensko-digital/ops) on how to create `Connector::Tenant` and thus connect the backoffice instance to the app.

```
new_backoffice_data = {
  name: "MÚ Staré Mesto",
  url: "https://ops.dev.slovensko.digital/connector/webhook",
  connector_zammad_url: "https://staremesto-ba.ops.dev.slovensko.digital/",
  receive_customer_activities: true,
  connector_zammad_api_token: "<API_TOKEN>",
  connector_zammad_webhook_secret: "<WEBHOOK_SECRET>"
}
```

### Deploy!

Run `Deploy to DEV` or `Deploy to PROD` with the new destination. The action offers it only once the new option is on the `main` branch.

### Reindex Elastic

From local computer use `kamal reindex_elastic -d dev_staremesto_ba` to set up the elastisearch indexes for the first time.
