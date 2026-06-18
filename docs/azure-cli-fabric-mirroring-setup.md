# Azure CLI — MySQL to Fabric Mirroring Setup

> ⚠️ **DISCLAIMER:** This guide is for demonstration purposes only. Review all configurations before using in production.

This guide provides step-by-step Azure CLI commands to configure an existing Azure Database for MySQL Flexible Server for Microsoft Fabric mirroring. It is intended for users who are new to the Azure CLI.

---

## Prerequisites

- [Azure CLI](https://learn.microsoft.com/cli/azure/install-azure-cli) installed (`az --version` to verify)
- An existing Azure MySQL Flexible Server with sample data loaded
- A Microsoft Fabric workspace with **F64 or higher** capacity

---

## Step 0: Login and Set Defaults

```bash
# Login to Azure (opens a browser window)
az login

# Confirm you're in the right subscription
az account show --output table

# (Optional) Switch subscription if needed
# az account set --subscription "<subscription-name-or-id>"
```

Set variables you'll reuse throughout this guide. Replace the placeholder values:

```bash
# --- EDIT THESE VALUES ---
RESOURCE_GROUP="rg-mysql-demo"
SERVER_NAME="mysql-flex-rg-mysql-demo"   # Your MySQL Flexible Server name
DATABASE_NAME="ecommerce_demo"
ADMIN_USER="mysqladmin"                  # Your admin username
# -------------------------
```

---

## Step 1: Verify Server Exists and Is Running

```bash
az mysql flexible-server show \
  --resource-group $RESOURCE_GROUP \
  --name $SERVER_NAME \
  --query "{name:name, state:state, fullyQualifiedDomainName:fullyQualifiedDomainName, version:version}" \
  --output table
```

You should see `state: Ready` and note the FQDN (e.g., `mysql-flex-rg-mysql-demo.mysql.database.azure.com`).

---

## Step 2: Configure Server Parameters for Fabric Mirroring

Fabric mirroring uses MySQL's binary log (binlog) for change data capture. These parameters **must** be set correctly:

```bash
# Enable ROW-based binary logging (required for CDC)
az mysql flexible-server parameter set \
  --resource-group $RESOURCE_GROUP \
  --server-name $SERVER_NAME \
  --name binlog_format \
  --value ROW

# Full row image so Fabric gets complete before/after state
az mysql flexible-server parameter set \
  --resource-group $RESOURCE_GROUP \
  --server-name $SERVER_NAME \
  --name binlog_row_image \
  --value FULL

# Retain binlogs for at least 24 hours (86400 seconds)
az mysql flexible-server parameter set \
  --resource-group $RESOURCE_GROUP \
  --server-name $SERVER_NAME \
  --name binlog_expire_logs_seconds \
  --value 86400

# Enforce SSL/TLS connections
az mysql flexible-server parameter set \
  --resource-group $RESOURCE_GROUP \
  --server-name $SERVER_NAME \
  --name require_secure_transport \
  --value ON
```

### Verify the parameters were applied

```bash
az mysql flexible-server parameter list \
  --resource-group $RESOURCE_GROUP \
  --server-name $SERVER_NAME \
  --query "[?name=='binlog_format' || name=='binlog_row_image' || name=='binlog_expire_logs_seconds' || name=='log_bin' || name=='require_secure_transport'].{Parameter:name, Value:value}" \
  --output table
```

Expected output:

| Parameter                  | Value |
|----------------------------|-------|
| binlog_format              | ROW   |
| binlog_row_image           | FULL  |
| binlog_expire_logs_seconds | 86400 |
| log_bin                    | ON    |
| require_secure_transport   | ON    |

> **Note:** `log_bin` is read-only on Azure MySQL Flexible Server and is ON by default. You cannot change it via CLI — just verify it shows ON.

---

## Step 3: Configure Network Access

Fabric needs to reach your MySQL server on port 3306. You have two options:

### Option A: Allow Azure Services (Simplest for Demo)

This allows all Azure services (including Microsoft Fabric) to connect:

```bash
# Allow Azure services to connect (start=0.0.0.0, end=0.0.0.0 is special syntax)
az mysql flexible-server firewall-rule create \
  --resource-group $RESOURCE_GROUP \
  --name $SERVER_NAME \
  --rule-name "AllowAzureServices" \
  --start-ip-address 0.0.0.0 \
  --end-ip-address 0.0.0.0
```

### Option B: Allow Specific IPs (More Secure)

If you know the Fabric connector IP ranges for your region:

```bash
az mysql flexible-server firewall-rule create \
  --resource-group $RESOURCE_GROUP \
  --name $SERVER_NAME \
  --rule-name "AllowFabricRange1" \
  --start-ip-address <start-ip> \
  --end-ip-address <end-ip>
```

### Verify Firewall Rules

```bash
az mysql flexible-server firewall-rule list \
  --resource-group $RESOURCE_GROUP \
  --name $SERVER_NAME \
  --output table
```

---

## Step 4: Create a Dedicated Fabric Mirroring User

Connect to MySQL and create a least-privilege user for Fabric. You'll need a MySQL client:

```bash
# Connect using Azure CLI (interactive MySQL session)
az mysql flexible-server connect \
  --name $SERVER_NAME \
  --admin-user $ADMIN_USER \
  --admin-password "<your-admin-password>" \
  --database $DATABASE_NAME \
  --interactive
```

**Alternative:** Use the `mysql` command-line client directly:

```bash
mysql -h "${SERVER_NAME}.mysql.database.azure.com" \
  -u $ADMIN_USER \
  -p \
  --ssl-mode=REQUIRED
```

Once connected, run these SQL statements:

```sql
-- Create dedicated mirroring user
CREATE USER 'fabric_mirror'@'%' IDENTIFIED BY '<STRONG_PASSWORD_HERE>';

-- Grant minimum required permissions
GRANT SELECT, REPLICATION SLAVE, REPLICATION CLIENT ON *.* TO 'fabric_mirror'@'%';

FLUSH PRIVILEGES;

-- Verify the user was created with correct grants
SHOW GRANTS FOR 'fabric_mirror'@'%';
```

**What each permission does:**

| Permission          | Purpose                                              |
|---------------------|------------------------------------------------------|
| SELECT              | Read table data for initial snapshot                  |
| REPLICATION SLAVE   | Stream binlog events (change data capture)           |
| REPLICATION CLIENT  | Query replication status and binary log metadata      |

> ⚠️ Replace `<STRONG_PASSWORD_HERE>` with a secure password. Store it safely — you'll need it when configuring the Fabric connector.

---

## Step 5: Verify Everything Before Configuring Fabric

Run these checks from the MySQL session to confirm readiness:

```sql
-- 1. Binary logging is enabled and configured correctly
SHOW VARIABLES LIKE 'log_bin';                  -- Expected: ON
SHOW VARIABLES LIKE 'binlog_format';            -- Expected: ROW
SHOW VARIABLES LIKE 'binlog_row_image';         -- Expected: FULL
SHOW VARIABLES LIKE 'binlog_expire_logs_seconds'; -- Expected: 86400

-- 2. Tables have primary keys (required for mirroring)
SELECT TABLE_NAME, COLUMN_NAME
FROM INFORMATION_SCHEMA.KEY_COLUMN_USAGE
WHERE TABLE_SCHEMA = 'ecommerce_demo'
  AND CONSTRAINT_NAME = 'PRIMARY'
ORDER BY TABLE_NAME;

-- 3. Verify the mirroring user can connect and replicate
-- (disconnect and reconnect as fabric_mirror to test)
```

Test connectivity with the new user:

```bash
mysql -h "${SERVER_NAME}.mysql.database.azure.com" \
  -u fabric_mirror \
  -p \
  --ssl-mode=REQUIRED \
  -e "SHOW GRANTS; SELECT COUNT(*) FROM ecommerce_demo.customers;"
```

---

## Step 6: Configure Mirroring in Fabric Portal

With the server properly configured, go to the Fabric portal:

1. Open your **Microsoft Fabric workspace**
2. Click **+ New** → **Mirrored Database**
3. Select **Azure MySQL** as the source type
4. Enter connection details:
   - **Server**: `<SERVER_NAME>.mysql.database.azure.com`
   - **Port**: `3306`
   - **Database**: `ecommerce_demo`
   - **Username**: `fabric_mirror`
   - **Password**: (the password you created in Step 4)
   - **SSL**: Required (enabled by default)
5. Click **Test Connection** — it should succeed
6. Select tables to mirror: `customers`, `products`, `orders`, `order_items`
7. Enable **Initial Snapshot**
8. Click **Start Mirroring**

---

## Troubleshooting

### "Connection refused" or "Cannot connect"

```bash
# Check server is running
az mysql flexible-server show \
  --resource-group $RESOURCE_GROUP \
  --name $SERVER_NAME \
  --query "state"

# List firewall rules — is AllowAzureServices present?
az mysql flexible-server firewall-rule list \
  --resource-group $RESOURCE_GROUP \
  --name $SERVER_NAME \
  --output table

# Test connectivity from your machine
mysql -h "${SERVER_NAME}.mysql.database.azure.com" -u $ADMIN_USER -p --ssl-mode=REQUIRED -e "SELECT 1;"
```

### "Access denied" or "Permission denied"

```bash
# Reconnect as admin and check the user grants
mysql -h "${SERVER_NAME}.mysql.database.azure.com" -u $ADMIN_USER -p --ssl-mode=REQUIRED \
  -e "SHOW GRANTS FOR 'fabric_mirror'@'%';"
```

Expected output should include:
```
GRANT SELECT, REPLICATION SLAVE, REPLICATION CLIENT ON *.* TO 'fabric_mirror'@'%'
```

If permissions are missing, re-run the GRANT statement from Step 4.

### "Binlog not enabled" or "Unsupported binlog format"

```bash
# Re-check parameters via CLI
az mysql flexible-server parameter show \
  --resource-group $RESOURCE_GROUP \
  --server-name $SERVER_NAME \
  --name binlog_format \
  --query "value"

az mysql flexible-server parameter show \
  --resource-group $RESOURCE_GROUP \
  --server-name $SERVER_NAME \
  --name binlog_row_image \
  --query "value"
```

If values are wrong, re-run the `az mysql flexible-server parameter set` commands from Step 2.

### "Table does not have a primary key"

All tables in this demo have primary keys. If you added custom tables, ensure they have an explicit `PRIMARY KEY`:

```sql
-- Check which tables are missing primary keys
SELECT t.TABLE_NAME
FROM INFORMATION_SCHEMA.TABLES t
LEFT JOIN INFORMATION_SCHEMA.TABLE_CONSTRAINTS tc
  ON t.TABLE_NAME = tc.TABLE_NAME
  AND t.TABLE_SCHEMA = tc.TABLE_SCHEMA
  AND tc.CONSTRAINT_TYPE = 'PRIMARY KEY'
WHERE t.TABLE_SCHEMA = 'ecommerce_demo'
  AND t.TABLE_TYPE = 'BASE TABLE'
  AND tc.CONSTRAINT_NAME IS NULL;
```

---

## Quick Reference — All CLI Commands in Order

```bash
# 1. Set parameters
az mysql flexible-server parameter set --resource-group $RESOURCE_GROUP --server-name $SERVER_NAME --name binlog_format --value ROW
az mysql flexible-server parameter set --resource-group $RESOURCE_GROUP --server-name $SERVER_NAME --name binlog_row_image --value FULL
az mysql flexible-server parameter set --resource-group $RESOURCE_GROUP --server-name $SERVER_NAME --name binlog_expire_logs_seconds --value 86400
az mysql flexible-server parameter set --resource-group $RESOURCE_GROUP --server-name $SERVER_NAME --name require_secure_transport --value ON

# 2. Allow Azure services through firewall
az mysql flexible-server firewall-rule create --resource-group $RESOURCE_GROUP --name $SERVER_NAME --rule-name "AllowAzureServices" --start-ip-address 0.0.0.0 --end-ip-address 0.0.0.0

# 3. Create replication user (via mysql client)
mysql -h "${SERVER_NAME}.mysql.database.azure.com" -u $ADMIN_USER -p --ssl-mode=REQUIRED -e "
CREATE USER 'fabric_mirror'@'%' IDENTIFIED BY '<STRONG_PASSWORD>';
GRANT SELECT, REPLICATION SLAVE, REPLICATION CLIENT ON *.* TO 'fabric_mirror'@'%';
FLUSH PRIVILEGES;"

# 4. Verify
az mysql flexible-server parameter list --resource-group $RESOURCE_GROUP --server-name $SERVER_NAME --query "[?name=='binlog_format' || name=='binlog_row_image' || name=='binlog_expire_logs_seconds'].{Parameter:name, Value:value}" --output table
```

---

## Common Azure CLI Tips

| Task | Command |
|------|---------|
| List all servers | `az mysql flexible-server list --output table` |
| Show server details | `az mysql flexible-server show -g $RESOURCE_GROUP -n $SERVER_NAME` |
| List databases | `az mysql flexible-server db list -g $RESOURCE_GROUP -s $SERVER_NAME --output table` |
| List parameters | `az mysql flexible-server parameter list -g $RESOURCE_GROUP -s $SERVER_NAME --output table` |
| Show one parameter | `az mysql flexible-server parameter show -g $RESOURCE_GROUP -s $SERVER_NAME -n binlog_format` |
| List firewall rules | `az mysql flexible-server firewall-rule list -g $RESOURCE_GROUP -n $SERVER_NAME --output table` |
| Delete firewall rule | `az mysql flexible-server firewall-rule delete -g $RESOURCE_GROUP -n $SERVER_NAME --rule-name "RuleName"` |
| Restart server | `az mysql flexible-server restart -g $RESOURCE_GROUP -n $SERVER_NAME` |

> **Tip:** Add `--output table` to any command for human-readable output. Use `--output json` for scripting.
