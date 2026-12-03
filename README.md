# Overwatch install kit

---

<table>
  <tr>
    <td width="200">
      <a href="https://youtu.be/HPNYuGkkx70"><img src="https://img.youtube.com/vi/HPNYuGkkx70/maxresdefault.jpg" width="200" alt="Watch the demo video"></a>
    </td>
    <td valign="middle">
      <h3><a href="https://youtu.be/HPNYuGkkx70">▶ Watch the demo video</a></h3>
      Opens on YouTube.
    </td>
  </tr>
</table>

---

> [!IMPORTANT]
>
> **This is a sample repo, not a production install.**
>
> To try Overwatch, use this kit to start it on your own machine. Then connect a **dev or test** Metabase to it to explore Overwatch.
>
> To run Overwatch in your own infrastructure, use this kit as a guide. Point a DevOps engineer (or an AI agent) at this folder. It shows what Overwatch needs: the four services, their settings, the first-start scripts, and the ports. Use it to write your own Terraform, Helm, or other infrastructure-as-code. Don't run this `compose.yaml` as it is in production. For the full production steps, see the [Overwatch page on Docker Hub](https://hub.docker.com/r/metabase/overwatch).

Overwatch watches your Metabase for data exfiltration and other suspicious activity, such as unusual logins, unusual access to sensitive data, and risky sharing. It reads the application database of your Metabase all the time and analyzes it. It raises an alert when something looks wrong.

This kit starts everything Overwatch needs, **except your own Metabase**. When Overwatch is running, you add your Metabase to its list of monitored instances. You can add more than one instance.

## What the kit starts

| Service      | What it does                                                                                                                                 |
| ------------ | -------------------------------------------------------------------------------------------------------------------------------------------- |
| `overwatch`  | The Overwatch web UI and application. Port 8080.                                                                                             |
| `metabase`   | A **separate, new** Metabase (called OW-MB in this kit) that Overwatch uses. You don't need to log in to it. It's for Overwatch only.        |
| `postgres`   | One Postgres server with two databases: one for the detection state, and one for the app database of OW-MB.                                  |
| `clickhouse` | A warehouse which Overwatch uses to store the data it copies from the app databases of your monitored Metabases, and then analyzes it there. |

This kit uses two names. **OW-MB** is the Metabase that Overwatch runs for itself. A **monitored-MB** is any Metabase that Overwatch watches.

The images are [`metabase/overwatch`](https://hub.docker.com/r/metabase/overwatch), `metabase/metabase-enterprise`, `postgres`, and `clickhouse/clickhouse-server`. The versions are pinned in [compose.yaml](compose.yaml).

## What you need

| Item                                    | Detail                                                                                                                                 |
| --------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------- |
| Docker                                  | Docker Engine or Docker Desktop with Compose v2.                                                                                       |
| A Metabase instance you want to monitor | The monitored-MB. Enterprise edition, version **1.63 or later** on the latest patch release, with a **Postgres** application database. |
| License key                             | The **same key** your monitored-MB uses. See [use the same license key](#use-the-same-license-key).                                    |

## Use the same license key

Use the same license key that your self-hosted Metabase already uses. Overwatch checks the key, and sets it in its own OW-MB. Make sure the key has the features below turned on. If it doesn't, send this message to help@metabase.com:

> Please add these features to our license token: `serialization`, `embedding-sdk`, `sso-jwt`, `change-log`, `audit-app`.

Wait until Metabase confirms the features are on.

| Feature                                     | Used by                                                                                       |
| ------------------------------------------- | --------------------------------------------------------------------------------------------- |
| `serialization`, `embedding-sdk`, `sso-jwt` | Overwatch and OW-MB.                                                                          |
| `change-log`                                | The monitored-MB. Without it, Overwatch can't see changes to people, groups, and permissions. |
| `audit-app`                                 | The monitored-MB. Some detection rules need it.                                               |

## Start Overwatch

1. Make the config files:

   ```bash
   scripts/make-env.sh
   ```

   The script creates `.env` and `overwatch.yaml`, and fills in random secrets. It prints the Overwatch admin password one time. The password is also in `.env`.

2. Open `.env` and set `OW_LICENSE_TOKEN` to your license token.

   `OW_ADMIN_EMAIL` is already set to `admin@example.com`. Change it if you want a different login email.

3. Start the stack:

   ```bash
   docker compose up -d
   ```

   The first start takes a minute or two. Check the state:

   ```bash
   docker compose ps
   ```

   All four services must be `healthy`.

4. Open <http://localhost:8080> and log in with `OW_ADMIN_EMAIL` and `OW_ADMIN_PASSWORD`.

5. **Add your monitored-MB.** Follow [Add your Metabase to Overwatch](docs/add-your-metabase.md). Repeat the guide for each extra instance.

> [!IMPORTANT]
>
> **Overwatch shows nothing until you do step 5.** Next, open [Add your Metabase to Overwatch](docs/add-your-metabase.md) and follow it.

## Old suspicious activity shows up in the incident list

The first time, Overwatch reads 126 days of history. You can watch the progress on the instance's **Data pipeline** tab.

If your Metabase has suspicious activity in that history, Overwatch finds it, and the incidents show up in the incident list. Overwatch doesn't send notifications for them. It notifies you only about what it detects after the first read.

A new or quiet Metabase has little history, so you'll see few or no incidents. That's normal. Daily rules start with yesterday's data, so some incidents appear on the next day.

Overwatch reads each monitored-MB about once a minute. Reload the page to see new people and incidents, because the page doesn't refresh on its own.

## Simulate an alert to see how it looks

> [!WARNING]
>
> **Don't run this in production.** The script changes the Metabase it runs against. It turns on public sharing for the instance if it's off, and it makes a new question with a public link. Use a dev or test Metabase.

Run the script only to test how suspicious activity shows up in Overwatch. If you connected a new dev instance, or one without much activity, you won't see much. The script simulates an alert for you. It runs against a monitored-MB, not against Overwatch.

```bash
MB_URL=http://localhost:3000 MB_EMAIL=<admin email> MB_PASSWORD=<password> scripts/simulate-public-link.sh
```

The Metabase user must be an admin. The script needs `curl` and `jq`.

The script makes a new question and shares it with a public link. A minute or two later, Overwatch shows a **Public card** incident for the person who ran the script. To undo it, run the script again with `--cleanup <card id>`. The script prints the card ID.

## Day-to-day commands

| Task                  | Command                                  |
| --------------------- | ---------------------------------------- |
| See the state         | `docker compose ps`                      |
| Read the logs         | `docker compose logs -f overwatch`       |
| Stop (keep the data)  | `docker compose stop`                    |
| Start again           | `docker compose up -d`                   |
| Update the config     | Edit `.env`, then `docker compose up -d` |
| **Delete everything** | `docker compose down -v`                 |

## Don't commit the secrets

`.env` and `overwatch.yaml` hold secrets. Both are in `.gitignore`, so don't commit them.

## Files in this kit

| Path                              | Purpose                                                                    |
| --------------------------------- | -------------------------------------------------------------------------- |
| `compose.yaml`                    | The four services (Overwatch, OW-MB, Postgres, ClickHouse).                |
| `.env.example`                    | All settings, with notes.                                                  |
| `overwatch.yaml.example`          | Optional: add instances from a file instead of the UI.                     |
| `scripts/make-env.sh`             | Makes `.env` and `overwatch.yaml`.                                         |
| `scripts/simulate-public-link.sh` | Demo: makes a public link on a monitored-MB, so Overwatch raises an alert. |
| `init/`, `config/`                | First-start scripts and ClickHouse settings. Don't edit them.              |
| `docs/add-your-metabase.md`       | How to add a monitored-MB. Repeat it for more instances.                   |
