#!/bin/bash
# Runs once, on an empty MySQL volume: one database and one least-privilege user per app.
set -euo pipefail
mysql -uroot -p"$MYSQL_ROOT_PASSWORD" <<SQL
CREATE DATABASE IF NOT EXISTS adserver CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
CREATE DATABASE IF NOT EXISTS adnetwork CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
CREATE USER IF NOT EXISTS 'adserver'@'%' IDENTIFIED BY '${ADSERVER_DB_PASSWORD}';
CREATE USER IF NOT EXISTS 'adnetwork'@'%' IDENTIFIED BY '${ADNETWORK_DB_PASSWORD}';
GRANT ALL PRIVILEGES ON adserver.* TO 'adserver'@'%';
GRANT ALL PRIVILEGES ON adnetwork.* TO 'adnetwork'@'%';
FLUSH PRIVILEGES;
SQL
