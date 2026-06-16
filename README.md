# ⚠️ **DISCLAIMER:** This code is for example and demonstration purposes only. Use with caution in production environments. Review all configurations, credentials, and security settings before deploying to any production system.

# MySQL Mirroring Demo — Azure MySQL to Microsoft Fabric

Sample e-commerce application that demonstrates Azure Database for MySQL Flexible Server as an operational store and Microsoft Fabric mirroring for near-real-time analytics.

## Architecture

```text
+------------------+      +-------------------+      +----------------------------------+
| Angular 17 SPA   | ---> | FastAPI REST API  | ---> | Azure Database for MySQL         |
| (Angular Material)|      | (SQLAlchemy ORM)  |      | Flexible Server                  |
+------------------+      +-------------------+      +-------------------+--------------+
                                                                   |
                                                                   | CDC / Binlog
                                                                   v
                                                    +----------------------------------+
                                                    | Microsoft Fabric                 |
                                                    | Mirrored Database                |
                                                    +----------------------------------+
```

## Tech Stack

- Azure Database for MySQL Flexible Server (B_Standard_B1ms, v8.0.21)
- Python FastAPI backend with SQLAlchemy ORM
- Angular 17 frontend with Angular Material
- Terraform for infrastructure provisioning

## Prerequisites

- Azure subscription
- Terraform >= 1.0
- Python 3.10+
- Node.js 18+ and Angular CLI
- MySQL client (optional, for manual queries)

## Quick Start

### Step 1: Deploy Azure MySQL with Terraform

```bash
cd terraform
cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars with your values
terraform init
terraform plan
terraform apply
```

### Step 2: Create Schema and Seed Data

```bash
mysql -h <server-fqdn> -u <admin-user> -p --ssl-mode=REQUIRED < database/schema.sql
mysql -h <server-fqdn> -u <admin-user> -p --ssl-mode=REQUIRED < database/seed.sql
```

### Step 3: Run the Backend

```bash
cd backend
python -m venv .venv
# Windows: .venv\Scripts\activate  |  macOS/Linux: source .venv/bin/activate
pip install -r requirements.txt
cp .env.example .env
# Edit .env with your MySQL connection details
uvicorn main:app --reload --port 8000
```

> API docs are available at http://localhost:8000/docs

### Step 4: Run the Frontend

```bash
cd frontend
npm install
ng serve
```

> App is available at http://localhost:4200

## API Reference

All endpoints are served under `/api`.

| Method | Path | Description |
|---|---|---|
| GET | `/api/health` | Health check endpoint for API availability. |
| GET | `/api/customers` | List customers with pagination support. |
| POST | `/api/customers` | Create a new customer. |
| GET | `/api/customers/{id}` | Get a customer by ID. |
| PUT | `/api/customers/{id}` | Update a customer by ID. |
| DELETE | `/api/customers/{id}` | Delete a customer by ID. |
| GET | `/api/products` | List products with pagination and optional category / active filter. |
| POST | `/api/products` | Create a new product. |
| GET | `/api/products/{id}` | Get a product by ID. |
| PUT | `/api/products/{id}` | Update a product by ID. |
| DELETE | `/api/products/{id}` | Delete a product by ID. |
| GET | `/api/orders` | List orders with pagination and customer information. |
| POST | `/api/orders` | Create an order with nested items and automatic pricing. |
| GET | `/api/orders/{id}` | Get an order with items and related products. |
| PUT | `/api/orders/{id}` | Update order status only. |
| DELETE | `/api/orders/{id}` | Delete an order and cascade delete order items. |

## Microsoft Fabric Mirroring Guide

### 6.1 Overview

Microsoft Fabric mirroring continuously copies operational data from a transactional source into Fabric so analytics teams can query current data without building and maintaining a custom ingestion pipeline. For Azure Database for MySQL Flexible Server, Fabric reads the initial state of selected tables and then tracks ongoing changes from the MySQL binary log.

This matters because the same MySQL database can continue serving the application while Fabric receives inserts, updates, and deletes in near-real time. In practice, Fabric uses MySQL change data capture behavior from the binlog to maintain the mirrored copy with latency that is typically measured in seconds to minutes, depending on workload, capacity, and network conditions.

### 6.2 Prerequisites

- Microsoft Fabric workspace with F64 or higher capacity
- Azure Database for MySQL Flexible Server with binlog enabled (already configured by the Terraform deployment)
- Network connectivity between Microsoft Fabric and the MySQL server
- Source tables designed for replication-friendly patterns such as explicit primary keys and supported column types

### 6.3 Create a Dedicated Replication User

Use a dedicated least-privilege account instead of reusing the application or admin account.

```sql
-- Create a least-privilege user for Fabric mirroring
CREATE USER 'fabric_mirror'@'%' IDENTIFIED BY '<strong_password_here>';

-- Grant only required permissions
GRANT SELECT, REPLICATION SLAVE, REPLICATION CLIENT ON *.* TO 'fabric_mirror'@'%';

FLUSH PRIVILEGES;
```

Permission rationale:

- `SELECT`: allows Fabric to perform the initial snapshot and read table contents.
- `REPLICATION SLAVE`: allows Fabric to consume change events from the MySQL binlog stream.
- `REPLICATION CLIENT`: allows Fabric to inspect replication metadata and binary log state.

For production, scope access to approved networks only, store the password in a secret manager, and rotate the credential regularly.

### 6.4 Verify Server Configuration

The Terraform deployment should already apply the required MySQL settings, but validate them before enabling mirroring:

```sql
-- Verify binary logging configuration
SHOW VARIABLES LIKE 'binlog_format';       -- Should be ROW
SHOW VARIABLES LIKE 'binlog_row_image';    -- Should be FULL
SHOW VARIABLES LIKE 'log_bin';             -- Should be ON
SHOW VARIABLES LIKE 'binlog_expire_logs_seconds'; -- Should be >= 86400
```

Recommended expectations:

- `binlog_format = ROW` ensures row-level change events are emitted.
- `binlog_row_image = FULL` ensures complete row state is available for update/delete replay.
- `log_bin = ON` confirms binary logging is enabled.
- `binlog_expire_logs_seconds >= 86400` helps prevent Fabric from missing changes if the connector is delayed.

### 6.5 SSL/TLS Configuration

- SSL is enforced by Terraform through `require_secure_transport = ON`.
- For the Fabric connection, download and trust the DigiCert Global Root G2 CA certificate used by Azure Database for MySQL.
- Use Microsoft guidance for current Azure MySQL SSL certificate details: https://learn.microsoft.com/azure/mysql/flexible-server/concepts-ssl-connection-security

Production recommendations:

- Never disable certificate validation for convenience.
- Keep server certificates and trust chains aligned with current Microsoft guidance.
- Re-test connectivity after certificate rotation events.

### 6.6 Configure Mirroring in Fabric Portal

1. Open your target Microsoft Fabric workspace.
2. Select **New**.
3. Choose **Mirrored Database**.
4. Select **Azure MySQL** as the source.
5. Enter the server FQDN, port `3306`, and the target database name.
6. Authenticate with the dedicated `fabric_mirror` account.
7. Test connectivity and confirm SSL/TLS requirements.
8. Select the tables to mirror: `customers`, `products`, `orders`, and `order_items`.
9. Enable an initial snapshot for the first synchronization so Fabric has a complete starting copy.
10. Review the configuration summary and start mirroring.

Operational note: initial load duration depends on table size, network throughput, and Fabric capacity. For this demo dataset, the snapshot should complete quickly.

### 6.7 Monitoring & Validation

After mirroring starts, validate both health and data quality:

- Check the mirroring item status in the Fabric portal for running state, last successful sync, and any reported errors.
- Compare row counts between the source MySQL database and the mirrored tables, especially after the first snapshot.
- Run targeted validation queries for recent orders and updates to confirm inserts, updates, and deletes appear in Fabric.
- Set up alerts for sync failures, prolonged lag, or connection interruptions using your Fabric and Azure monitoring strategy.
- Expect near-real-time latency; typical replication delay is seconds to minutes rather than instantaneous delivery.

Useful validation examples:

```sql
SELECT COUNT(*) FROM customers;
SELECT COUNT(*) FROM products;
SELECT COUNT(*) FROM orders;
SELECT COUNT(*) FROM order_items;
```

For production workloads, add periodic reconciliation checks such as row-count comparisons, aggregate comparisons by date, and checksum-based sampling for high-value tables.

### 6.8 Troubleshooting

Common issues and responses:

- **Missing primary key**: mirrored tables should have explicit primary keys. This demo schema already defines integer primary keys on all core tables.
- **Unsupported column type**: avoid generated or computed columns and validate source schema compatibility before onboarding more tables.
- **Connection refused**: verify firewall rules, DNS resolution, allowed public access or private connectivity, and SSL/TLS requirements.
- **Replication lag**: inspect server load, Fabric capacity, network latency, and whether binlog retention is long enough to tolerate transient outages.
- **Permission denied**: re-check that the `fabric_mirror` account has `SELECT`, `REPLICATION SLAVE`, and `REPLICATION CLIENT`.

Additional checks:

- Confirm the server is reachable from Fabric on port `3306`.
- Re-run the server variable checks if mirroring fails after a configuration change.
- Verify the selected tables still include supported schema patterns after application changes.

### 6.9 Production Hardening Recommendations

- Use Private Endpoints instead of public access whenever possible.
- Store application and replication credentials in Azure Key Vault.
- Enable Azure Monitor, diagnostic settings, and centralized log retention.
- Consider mirroring from a read replica to reduce impact on the primary production workload.
- Configure automated alerting for replication failures, disconnects, and sustained lag.
- Implement recurring data validation checks such as row-count and checksum comparisons.
- Rotate the replication user credentials on a regular schedule and document the rotation process.
- Review least-privilege access, firewall scopes, and network segmentation as part of every deployment.

## Project Structure

```text
mysql-demo/
├── terraform/          # Azure MySQL Flexible Server IaC
│   ├── main.tf
│   ├── variables.tf
│   ├── outputs.tf
│   └── terraform.tfvars.example
├── database/           # Schema + seed
│   ├── schema.sql      # customers, products, orders, order_items (InnoDB, INT PKs)
│   └── seed.sql        # 10 customers, 15 products, 8 orders, 22 order_items
├── backend/            # Python FastAPI REST API
│   ├── main.py
│   ├── config.py
│   ├── models.py
│   ├── routes/
│   └── .env.example
├── frontend/           # Angular 17 + Material
│   ├── src/
│   ├── angular.json
│   └── proxy.conf.json
└── docs/               # Internal docs (not shared)
```

## License

This project is licensed under the MIT License. See `LICENSE` for details.

## Contributing

Contributions are welcome. Please open an issue or pull request with a clear description of the proposed change, keep updates focused, and validate relevant backend or frontend behavior before submitting.
