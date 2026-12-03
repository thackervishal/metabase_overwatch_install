# Add your Metabase to Overwatch

Do these steps in order. To monitor more than one Metabase, repeat them for each one.

## 1. Check your Metabase

| Check                                  | How                                                                                                               |
| -------------------------------------- | ----------------------------------------------------------------------------------------------------------------- |
| Enterprise edition                     | **Admin > Settings > License** shows an active token.                                                             |
| Version 1.63 or later, latest patch    | **Admin > Troubleshooting**, or the bottom of the **Help** menu.                                                  |
| Postgres application database          | Overwatch only works with Postgres. If your application database is H2 or anything else, this won't work.         |
| Token has `change-log` and `audit-app` | If not, ask help@metabase.com to add them. See [Use the same license key](../README.md#use-the-same-license-key). |

Check that the change log table exists. Connect to the application database and run:

```sql
SELECT count(*) FROM change_log;
```

If the table doesn't exist, upgrade Metabase to the latest patch release of your version (1.63 or later). On a new or quiet instance, the table can be empty. That's normal.

## 2. Make a read-only login

Connect to the application database of the monitored-MB (not a data warehouse) as a user that can create roles. Replace the three values in angle brackets, then run all the statements as one script.

| Value       | Meaning                                                                                                                                                                                                                                                 |
| ----------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `<db>`      | The name of the Metabase application database.                                                                                                                                                                                                          |
| `<pw>`      | The password for the new `overwatch_ro` login. Choose a new one. Use letters and digits only.                                                                                                                                                           |
| `<mb_user>` | The user that the monitored-MB uses to connect to its own application database (`MB_DB_USER`). The last two statements let the new `overwatch_ro` user also read tables that Metabase adds to its application database during future Metabase upgrades. |

```sql
CREATE ROLE overwatch_ro LOGIN PASSWORD '<pw>';
GRANT CONNECT ON DATABASE "<db>" TO overwatch_ro;
GRANT USAGE ON SCHEMA public TO overwatch_ro;
GRANT SELECT ON ALL TABLES IN SCHEMA public TO overwatch_ro;
GRANT SELECT ON ALL SEQUENCES IN SCHEMA public TO overwatch_ro;
ALTER DEFAULT PRIVILEGES FOR ROLE "<mb_user>" IN SCHEMA public GRANT SELECT ON TABLES TO overwatch_ro;
ALTER DEFAULT PRIVILEGES FOR ROLE "<mb_user>" IN SCHEMA public GRANT SELECT ON SEQUENCES TO overwatch_ro;
```

To check the login, connect as `overwatch_ro` and run `SELECT count(*) FROM change_log;`.

## 3. Make sure Overwatch can reach the database

The Overwatch container must be able to reach the database host and port.

If the database runs in Docker on the same machine as this kit, use `host.docker.internal` as the host. Use the port published on the machine, not the port inside the database container. To find it, run `docker ps` and take the left number in a line like `0.0.0.0:15402->5432/tcp`.

## 4. Add the instance in the web UI

1. Open <http://localhost:8080> and log in.
2. Go to **Instances**, then select **Register instance**.
3. Fill in the form:

   | Field             | Value                                                                                   |
   | ----------------- | --------------------------------------------------------------------------------------- |
   | Instance URL      | The URL that people open to reach Metabase, for example `https://metabase.example.com`. |
   | Instance ID       | Lowercase letters, numbers, and dashes, for example `prod`. You can't change it later.  |
   | Display name      | The name that Overwatch shows.                                                          |
   | Host              | The database host from step 3.                                                          |
   | Port              | The database port from step 3.                                                          |
   | Database name     | The name of the Metabase application database.                                          |
   | Database username | `overwatch_ro`, the login from step 2.                                                  |
   | Database password | The `<pw>` value from step 2.                                                           |

4. Select **Test**. If you get an error, take a look at [Fix common errors](#fix-common-errors).
5. Select **Save**.

## 5. Check that the data checks pass

Open the instance in Overwatch. First, Overwatch copies the state tables once and reads the last 126 days of activity. Then it switches to monitoring and reads your Metabase about once a minute. Reload the page to see new data.

On the **Data pipeline** tab, all data checks must pass.

| Check                                          | What a failure means                                     |
| ---------------------------------------------- | -------------------------------------------------------- |
| liveness, progress, config, identity, sequence | **Critical.** The data isn't safe to use.                |
| late, log_gap                                  | Medium. The data is behind, or the change log has a gap. |

## Fix common errors

| Symptom                                                                      | Likely cause and fix                                                                                       |
| ---------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------- |
| Test fails with "connection refused", "timeout", or "Network is unreachable" | Overwatch can't reach the host or port. Check the host and port from step 3.                               |
| "password authentication failed"                                             | Wrong password. Run `ALTER ROLE overwatch_ro PASSWORD '<new>'`, then enter the new password in the form.   |
| "permission denied for table ..."                                            | The login can't read all tables. Run the grants from step 2 again.                                         |
| `log_gap` or `change_log` check fails                                        | The token has no `change-log` feature, or Metabase isn't on the latest patch of 1.63 or later. See step 1. |
| Overwatch shows no incidents                                                 | A quiet instance has none. Daily rules start with yesterday's data, so wait one day.                       |
| The Overwatch dashboards are empty                                           | Wait until the first read of the history ends.                                                             |

## Remove an instance

In the web UI, open the instance and select **Disable**. Overwatch stops reading it and keeps the data.
